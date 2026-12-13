import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/clinical_events_provider.dart';
import '../auth/session_provider.dart';
import '../config/app_config.dart';
import '../connectivity/connectivity_provider.dart';
import '../database/app_database.dart';
import '../database/database_executor.dart';
import '../network/api_client.dart';
import 'sync_state.dart';

/// Coordinates paginated bootstrap and delta pull sync via `GET /api/v1/sync/pull`.
class SyncEngine extends Notifier<SyncEngineState> {
  static const int _pageLimit = 100;
  Future<void>? _inFlightPull;

  @override
  SyncEngineState build() {
    return const SyncEngineState();
  }

  /// Triggers an initial bootstrap pull (e.g. after login) when online.
  Future<void> triggerBootstrap() async {
    await syncNow();
  }

  /// Triggers a manual or automatic delta pull from `GET /api/v1/sync/pull`.
  Future<void> syncNow() async {
    if (_inFlightPull != null) {
      await _inFlightPull;
      return;
    }
    final future = _runPull();
    _inFlightPull = future;
    try {
      await future;
    } finally {
      _inFlightPull = null;
    }
  }

  Future<void> _runPull() async {
    final connectivity = ref.read(connectivityProvider);
    if (!connectivity.isEffectivelyOnline) {
      state = state.copyWith(status: SyncStatus.offline, clearError: true);
      return;
    }

    final session = ref.read(sessionProvider);
    if (session is! SessionAuthenticated) {
      return;
    }
    final userId = session.user.id;
    if (userId.isEmpty) {
      return;
    }

    state = state.copyWith(status: SyncStatus.syncing, clearError: true);

    try {
      final db = ref.read(appDatabaseProvider);
      final dio = ref.read(apiClientProvider).dio;

      var syncStateRow = await (db.select(
        db.syncStates,
      )..where((t) => t.userId.equals(userId))).getSingleOrNull();
      var cursor = syncStateRow?.cursor;
      var hasReset = false;

      while (true) {
        final queryParams = <String, dynamic>{'limit': _pageLimit};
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
          continue;
        }

        await _persistPullPage(db, data);

        final hasMore = data['hasMore'] as bool? ?? false;
        final nextCursor = data['nextCursor'] as String?;

        if (hasMore) {
          cursor = nextCursor;
          continue;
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
                  cursor: Value(nextCursor),
                  lastSyncedAt: Value(now),
                  resetPending: const Value(false),
                ),
              );
        } else {
          await (db.update(
            db.syncStates,
          )..where((t) => t.userId.equals(userId))).write(
            SyncStatesCompanion(
              cursor: Value(nextCursor),
              lastSyncedAt: Value(now),
              resetPending: const Value(false),
            ),
          );
        }

        if (!ref.mounted) return;
        state = state.copyWith(
          status: SyncStatus.idle,
          lastSyncedAt: now,
          clearError: true,
        );
        ref.read(clinicalEpochProvider.notifier).notifyMutation();
        break;
      }
    } on DioException catch (e) {
      if (!ref.mounted) return;
      if (e.response?.statusCode == 401) {
        state = state.copyWith(
          status: SyncStatus.pausedAuthRequired,
          clearError: true,
        );
      } else if (_isNetworkError(e)) {
        state = state.copyWith(status: SyncStatus.offline, clearError: true);
      } else {
        state = state.copyWith(
          status: SyncStatus.error,
          errorMessage: 'Sync failed. Please try again.',
        );
      }
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: SyncStatus.error,
        errorMessage: 'Sync failed. Please try again.',
      );
    }
  }

  Future<void> _persistPullPage(
    AppDatabase db,
    Map<String, dynamic> data,
  ) async {
    await db.transaction(() async {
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
          await db
              .into(db.cachedChildren)
              .insertOnConflictUpdate(
                CachedChildrenCompanion.insert(
                  localId: id,
                  serverId: Value(id),
                  clientId: Value(raw['clientId'] as String?),
                  medicalRecordId: Value(raw['medicalRecordId'] as String?),
                  nik: Value(raw['nik'] as String?),
                  fullName: (raw['fullName'] as String?) ?? '',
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
          await db
              .into(db.cachedVisits)
              .insertOnConflictUpdate(
                CachedVisitsCompanion.insert(
                  localId: id,
                  serverId: Value(id),
                  clientId: Value(raw['clientId'] as String?),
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

  Future<void> _upsertCatalogs(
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

  Future<void> _removeChildrenIfUnreferenced(
    AppDatabase db,
    List<String> childIds,
  ) async {
    final outboxRows = await db.select(db.syncOutbox).get();
    final protectedIds = <String>{};
    for (final row in outboxRows) {
      if (row.targetServerId != null) protectedIds.add(row.targetServerId!);
      if (row.targetClientId != null) protectedIds.add(row.targetClientId!);
    }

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

  bool _isNetworkError(DioException e) {
    return e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError;
  }
}

/// Global provider for [SyncEngine].
final syncEngineProvider = NotifierProvider<SyncEngine, SyncEngineState>(
  SyncEngine.new,
);
