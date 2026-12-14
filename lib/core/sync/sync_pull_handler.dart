import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';
import 'sync_constants.dart';

/// Handles delta/bootstrap pull syncing (`GET /api/v1/sync/pull`) and
/// persisting pulled clinical/catalog pages into Drift.
class SyncPullHandler {
  const SyncPullHandler._();

  static const int pageLimit = 100;
  static const int maxPages = 200;

  /// Runs bootstrap or incremental delta pull until `hasMore == false`.
  ///
  /// Returns the timestamp at which the pull completed.
  static Future<DateTime> runPull(
    AppDatabase db,
    Dio dio,
    String userId,
  ) async {
    final syncStateRow = await (db.select(
      db.syncStates,
    )..where((t) => t.userId.equals(userId))).getSingleOrNull();
    var cursor = syncStateRow?.cursor;
    var hasReset = false;
    var pageCount = 0;

    while (true) {
      final queryParams = <String, dynamic>{'limit': pageLimit};
      if (cursor != null && cursor.isNotEmpty) {
        queryParams['cursor'] = cursor;
      }

      final response = await dio.get<Map<String, dynamic>>(
        AppConfig.syncPullEndpoint,
        queryParameters: queryParams,
      );
      final data = response.data ?? const <String, dynamic>{};

      final resetRequired = data['resetRequired'] as bool? ?? false;
      if (resetRequired) {
        if (hasReset) {
          throw StateError('Repeated resetRequired from sync/pull');
        }
        hasReset = true;
        await db.clearSyncedClinicalDataPreservingOutbox();
        cursor = null;
        pageCount++;
        if (pageCount >= maxPages) break;
        continue;
      }

      await _persistPullPage(db, data);
      pageCount++;

      final hasMore = data['hasMore'] as bool? ?? false;
      final nextCursor = data['nextCursor'] as String?;

      if (hasMore) {
        // Stop safely if the server signals more pages without advancing cursor
        // or if we hit the safety page cap.
        if (nextCursor == null || nextCursor.isEmpty || nextCursor == cursor) {
          break;
        }
        if (pageCount >= maxPages) {
          cursor = nextCursor;
          break;
        }
        cursor = nextCursor;
        continue;
      }

      if (nextCursor != null) {
        cursor = nextCursor;
      }
      break;
    }

    final now = DateTime.now();
    final existingState = await (db.select(
      db.syncStates,
    )..where((t) => t.userId.equals(userId))).getSingleOrNull();
    if (existingState == null) {
      await db
          .into(db.syncStates)
          .insert(
            SyncStatesCompanion.insert(
              userId: userId,
              cursor: Value(cursor),
              lastSyncedAt: Value(now),
              resetPending: const Value(false),
            ),
          );
    } else {
      await (db.update(
        db.syncStates,
      )..where((t) => t.userId.equals(userId))).write(
        SyncStatesCompanion(
          cursor: cursor != null ? Value(cursor) : const Value.absent(),
          lastSyncedAt: Value(now),
          resetPending: const Value(false),
        ),
      );
    }

    return now;
  }

  static Future<void> _persistPullPage(
    AppDatabase db,
    Map<String, dynamic> data,
  ) async {
    await db.transaction(() async {
      final protectedIds = await _loadProtectedOutboxIds(db);

      final catalogs = data['catalogs'] as Map<String, dynamic>?;
      if (catalogs != null) {
        await _upsertCatalogs(db, catalogs);
      }

      final schedules = data['posyanduSchedules'] as List<dynamic>?;
      if (schedules != null) {
        for (final raw in schedules.whereType<Map<String, dynamic>>()) {
          final id = raw['id'] as String?;
          if (id == null || id.isEmpty) continue;
          await db
              .into(db.cachedPosyanduSchedules)
              .insertOnConflictUpdate(
                CachedPosyanduSchedulesCompanion.insert(
                  id: id,
                  facilityId: Value(raw['facilityId'] as String?),
                  scheduledDate: Value(raw['scheduledDate'] as String?),
                  status: Value(raw['status'] as String?),
                  rawJson: jsonEncode(raw),
                ),
              );
        }
      }

      final children = data['children'] as List<dynamic>?;
      if (children != null) {
        for (final raw in children.whereType<Map<String, dynamic>>()) {
          final id = raw['id'] as String?;
          if (id == null || id.isEmpty) continue;
          final clientId = raw['clientId'] as String?;
          final matches =
              await (db.select(db.cachedChildren)..where(
                    (t) =>
                        t.serverId.equals(id) |
                        t.localId.equals(id) |
                        (clientId != null
                            ? t.clientId.equals(clientId)
                            : const Constant(false)),
                  ))
                  .get();
          final existing = await _pickAndCleanChildMatches(db, matches, id);
          if (existing != null &&
              (protectedIds.contains(id) ||
                  (clientId != null && protectedIds.contains(clientId)))) {
            continue;
          }
          await db
              .into(db.cachedChildren)
              .insertOnConflictUpdate(
                CachedChildrenCompanion.insert(
                  localId: existing?.localId ?? id,
                  serverId: Value(id),
                  clientId: Value(clientId ?? existing?.clientId),
                  medicalRecordId: Value(raw['medicalRecordId'] as String?),
                  nik: Value(raw['nik'] as String?),
                  fullName:
                      (raw['fullName'] as String?) ??
                      (raw['name'] as String?) ??
                      '',
                  wilayahId: Value(raw['wilayahId'] as String?),
                  version: Value((raw['version'] as num?)?.toInt() ?? 1),
                  isProvisional: const Value(false),
                  rawJson: jsonEncode(raw),
                ),
              );
        }
      }

      final visits = data['visits'] as List<dynamic>?;
      if (visits != null) {
        for (final raw in visits.whereType<Map<String, dynamic>>()) {
          final id = raw['id'] as String?;
          if (id == null || id.isEmpty) continue;
          final clientId = raw['clientId'] as String?;
          final matches =
              await (db.select(db.cachedVisits)..where(
                    (t) =>
                        t.serverId.equals(id) |
                        t.localId.equals(id) |
                        (clientId != null
                            ? t.clientId.equals(clientId)
                            : const Constant(false)),
                  ))
                  .get();
          final existing = await _pickAndCleanVisitMatches(db, matches, id);
          if (existing != null &&
              (protectedIds.contains(id) ||
                  (clientId != null && protectedIds.contains(clientId)))) {
            continue;
          }
          await db
              .into(db.cachedVisits)
              .insertOnConflictUpdate(
                CachedVisitsCompanion.insert(
                  localId: existing?.localId ?? id,
                  serverId: Value(id),
                  clientId: Value(clientId ?? existing?.clientId),
                  childServerId: Value(raw['childId'] as String?),
                  childMedicalRecordId: Value(
                    raw['childMedicalRecordId'] as String?,
                  ),
                  facilityId: Value(raw['facilityId'] as String?),
                  visitDate: Value(raw['visitDate'] as String?),
                  status: Value(raw['status'] as String?),
                  version: Value((raw['version'] as num?)?.toInt() ?? 1),
                  rawJson: jsonEncode(raw),
                ),
              );
        }
      }

      final removedChildIds = data['removedChildIds'] as List<dynamic>?;
      if (removedChildIds != null && removedChildIds.isNotEmpty) {
        await _removeChildrenIfUnreferenced(
          db,
          removedChildIds.whereType<String>().toList(),
        );
      }
    });
  }

  static Future<void> _upsertCatalogs(
    AppDatabase db,
    Map<String, dynamic> catalogs,
  ) async {
    final vaccines = catalogs['vaccines'] as List<dynamic>? ?? const [];
    for (final raw in vaccines.whereType<Map<String, dynamic>>()) {
      final id = raw['id'] as String?;
      if (id == null || id.isEmpty) continue;
      await db
          .into(db.cachedVaccines)
          .insertOnConflictUpdate(
            CachedVaccinesCompanion.insert(
              id: id,
              name: (raw['name'] as String?) ?? '',
              rawJson: jsonEncode(raw),
            ),
          );
    }

    final reactionTypes =
        catalogs['reactionTypes'] as List<dynamic>? ?? const [];
    for (final raw in reactionTypes.whereType<Map<String, dynamic>>()) {
      final id = raw['id'] as String?;
      if (id == null || id.isEmpty) continue;
      await db
          .into(db.cachedReactionTypes)
          .insertOnConflictUpdate(
            CachedReactionTypesCompanion.insert(
              id: id,
              name: (raw['name'] as String?) ?? '',
              rawJson: jsonEncode(raw),
            ),
          );
    }

    final wilayahList = catalogs['wilayah'] as List<dynamic>? ?? const [];
    for (final raw in wilayahList.whereType<Map<String, dynamic>>()) {
      final id = raw['id'] as String?;
      if (id == null || id.isEmpty) continue;
      await db
          .into(db.cachedWilayah)
          .insertOnConflictUpdate(
            CachedWilayahCompanion.insert(
              id: id,
              parentId: Value(raw['parentId'] as String?),
              level: Value(raw['level'] as String?),
              name: (raw['name'] as String?) ?? '',
              rawJson: jsonEncode(raw),
            ),
          );
    }

    final facilities = catalogs['facilities'] as List<dynamic>? ?? const [];
    for (final raw in facilities.whereType<Map<String, dynamic>>()) {
      final id = raw['id'] as String?;
      if (id == null || id.isEmpty) continue;
      await db
          .into(db.cachedFacilities)
          .insertOnConflictUpdate(
            CachedFacilitiesCompanion.insert(
              id: id,
              name: (raw['name'] as String?) ?? '',
              rawJson: jsonEncode(raw),
            ),
          );
    }
  }

  static Future<Set<String>> _loadProtectedOutboxIds(AppDatabase db) async {
    final outboxRows =
        await (db.select(db.syncOutbox)..where(
              (t) => t.status.isIn(const [
                OutboxStatus.pending,
                OutboxStatus.inFlight,
                OutboxStatus.conflict,
                OutboxStatus.rejected,
                OutboxStatus.dependencyFailed,
              ]),
            ))
            .get();
    final protectedIds = <String>{};
    for (final row in outboxRows) {
      if (row.targetServerId != null && row.targetServerId!.isNotEmpty) {
        protectedIds.add(row.targetServerId!);
      }
      if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
        protectedIds.add(row.targetClientId!);
      }
      try {
        final payload = jsonDecode(row.payloadJson);
        if (payload is Map<String, dynamic>) {
          final childClientId = payload['childClientId'];
          if (childClientId is String && childClientId.isNotEmpty) {
            protectedIds.add(childClientId);
          }
          final visitClientId = payload['visitClientId'];
          if (visitClientId is String && visitClientId.isNotEmpty) {
            protectedIds.add(visitClientId);
          }
        }
      } catch (_) {
        // Ignore malformed JSON payloads when collecting protected IDs.
      }
    }
    return protectedIds;
  }

  static Future<CachedChildrenData?> _pickAndCleanChildMatches(
    AppDatabase db,
    List<CachedChildrenData> matches,
    String serverId,
  ) async {
    if (matches.isEmpty) return null;
    if (matches.length == 1) return matches.first;
    final picked =
        matches.where((r) => r.serverId == serverId).firstOrNull ??
        matches.where((r) => r.localId == serverId).firstOrNull ??
        matches.first;
    final duplicateLocalIds = matches
        .where((r) => r.localId != picked.localId)
        .map((r) => r.localId)
        .toList();
    if (duplicateLocalIds.isNotEmpty) {
      await (db.delete(
        db.cachedChildren,
      )..where((t) => t.localId.isIn(duplicateLocalIds))).go();
    }
    return picked;
  }

  static Future<CachedVisit?> _pickAndCleanVisitMatches(
    AppDatabase db,
    List<CachedVisit> matches,
    String serverId,
  ) async {
    if (matches.isEmpty) return null;
    if (matches.length == 1) return matches.first;
    final picked =
        matches.where((r) => r.serverId == serverId).firstOrNull ??
        matches.where((r) => r.localId == serverId).firstOrNull ??
        matches.first;
    final duplicateLocalIds = matches
        .where((r) => r.localId != picked.localId)
        .map((r) => r.localId)
        .toList();
    if (duplicateLocalIds.isNotEmpty) {
      await (db.delete(
        db.cachedVisits,
      )..where((t) => t.localId.isIn(duplicateLocalIds))).go();
    }
    return picked;
  }

  static Future<void> _removeChildrenIfUnreferenced(
    AppDatabase db,
    List<String> childIds,
  ) async {
    final protectedIds = await _loadProtectedOutboxIds(db);

    for (final childId in childIds) {
      if (protectedIds.contains(childId)) continue;

      // Also protect if any cached visit for this child has a pending outbox row.
      final childVisits = await (db.select(
        db.cachedVisits,
      )..where((t) => t.childServerId.equals(childId))).get();
      final hasProtectedVisit = childVisits.any(
        (v) =>
            (v.serverId != null && protectedIds.contains(v.serverId)) ||
            (v.clientId != null && protectedIds.contains(v.clientId)),
      );
      if (hasProtectedVisit) continue;

      await (db.delete(
        db.cachedVisits,
      )..where((t) => t.childServerId.equals(childId))).go();
      await (db.delete(db.cachedChildren)..where(
            (t) => t.serverId.equals(childId) | t.localId.equals(childId),
          ))
          .go();
    }
  }
}
