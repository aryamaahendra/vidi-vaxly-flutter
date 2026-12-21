import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../utils/uuid_utils.dart';
import 'duplicate_conflict_resolver.dart';
import 'sync_constants.dart';

/// Summary of cascading local records affected by discarding an outbox item.
class DiscardImpact {
  const DiscardImpact({
    this.isProvisionalChild = false,
    this.childName,
    this.affectedVisitCount = 0,
  });

  final bool isProvisionalChild;
  final String? childName;
  final int affectedVisitCount;
}

/// Transactional resolution handlers for Sync Outbox conflicts.
///
/// Each handler updates the local SQLite database and `sync_outbox` atomically,
/// rotates `operationId` when resubmitting, and unblocks `dependency_failed`
/// downstream operations.
class ConflictResolver {
  const ConflictResolver._();

  /// Reads the cascading local impact of discarding [operationId] without
  /// modifying the database.
  static Future<DiscardImpact> previewDiscardImpact(
    AppDatabase db, {
    required String operationId,
  }) async {
    final row = await (db.select(
      db.syncOutbox,
    )..where((t) => t.operationId.equals(operationId))).getSingleOrNull();
    if (row == null) return const DiscardImpact();

    if (row.type == OutboxOpType.createChild &&
        row.targetClientId != null &&
        row.targetClientId!.isNotEmpty) {
      final childClientId = row.targetClientId!;
      final payload = decodeJsonMap(row.payloadJson);
      final childName = (payload?['name'] ?? payload?['fullName'])?.toString();
      final provisionalVisits =
          await (db.select(db.cachedVisits)..where(
                (t) =>
                    t.childClientId.equals(childClientId) & t.serverId.isNull(),
              ))
              .get();
      return DiscardImpact(
        isProvisionalChild: true,
        childName: childName,
        affectedVisitCount: provisionalVisits.length,
      );
    }

    return const DiscardImpact();
  }

  /// Updates the conflicted operation with merged [updatedPayload], rotates
  /// `baseVersion` to [serverVersion], assigns a new `operationId`, and unblocks
  /// downstream `dependency_failed` operations.
  static Future<void> resolveVersionConflictKeepMerged(
    AppDatabase db, {
    required String operationId,
    required Map<String, dynamic> updatedPayload,
    required int serverVersion,
  }) async {
    await db.transaction(() async {
      final row = await requireOutboxRow(db, operationId);
      await _updateCachedRecordFromMergedPayload(
        db,
        row: row,
        updatedPayload: updatedPayload,
        serverVersion: serverVersion,
      );
      await resubmitOutboxRow(
        db,
        row,
        payload: updatedPayload,
        baseVersion: serverVersion,
      );
      await _propagateBaseVersion(db, row, serverVersion);
      await unblockDependentOps(db, row.userId);
    });
  }

  /// Discards the conflicted local edit, adopts `serverRecordJson` into the
  /// local cache when available, and unblocks downstream operations.
  static Future<void> resolveVersionConflictDiscardLocal(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await requireOutboxRow(db, operationId);
      final serverRecord = decodeJsonMap(row.serverRecordJson);
      if (serverRecord != null) {
        if (row.type == OutboxOpType.updateChild) {
          await _adoptServerChild(db, row, serverRecord);
        } else if (row.type == OutboxOpType.updateVisit ||
            row.type == OutboxOpType.commitVisit) {
          await _adoptServerVisit(db, row, serverRecord);
        }
      }
      await (db.delete(
        db.syncOutbox,
      )..where((t) => t.seq.equals(row.seq))).go();
      final serverVersion = (serverRecord?['version'] as num?)?.toInt();
      if (serverVersion != null) {
        await _propagateBaseVersion(db, row, serverVersion);
      }
      await unblockDependentOps(db, row.userId);
    });
  }

  /// Discards any conflicted, rejected, or stuck outbox operation, cleans up
  /// any provisional local record or restores `serverRecordJson` when present,
  /// and unblocks eligible downstream operations.
  static Future<void> discardOutboxOperation(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await requireOutboxRow(db, operationId);
      await (db.delete(
        db.syncOutbox,
      )..where((t) => t.seq.equals(row.seq))).go();

      if (row.type == OutboxOpType.createChild &&
          row.targetClientId != null &&
          row.targetClientId!.isNotEmpty) {
        final childClientId = row.targetClientId!;
        await (db.delete(db.cachedChildren)..where(
              (t) =>
                  (t.clientId.equals(childClientId) |
                      t.localId.equals(childClientId)) &
                  t.isProvisional.equals(true),
            ))
            .go();

        final provisionalVisits =
            await (db.select(db.cachedVisits)..where(
                  (t) =>
                      t.childClientId.equals(childClientId) &
                      t.serverId.isNull(),
                ))
                .get();
        final discardedVisitClientIds = provisionalVisits
            .map((v) => v.clientId)
            .whereType<String>()
            .toSet();
        if (provisionalVisits.isNotEmpty) {
          await (db.delete(db.cachedVisits)..where(
                (t) => t.localId.isIn(provisionalVisits.map((v) => v.localId)),
              ))
              .go();
        }

        await _rejectDependentOpsForDiscardedParent(
          db,
          userId: row.userId,
          discardedChildClientId: childClientId,
          discardedVisitClientIds: discardedVisitClientIds,
        );
      } else if (row.type == OutboxOpType.createVisit &&
          row.targetClientId != null &&
          row.targetClientId!.isNotEmpty) {
        final visitClientId = row.targetClientId!;
        await (db.delete(db.cachedVisits)..where(
              (t) =>
                  (t.clientId.equals(visitClientId) |
                      t.localId.equals(visitClientId)) &
                  t.serverId.isNull(),
            ))
            .go();

        await _rejectDependentOpsForDiscardedParent(
          db,
          userId: row.userId,
          discardedVisitClientIds: {visitClientId},
        );
      } else {
        final serverRecord = decodeJsonMap(row.serverRecordJson);
        if (serverRecord != null) {
          if (row.type == OutboxOpType.updateChild) {
            await _adoptServerChild(db, row, serverRecord);
          } else if (row.type == OutboxOpType.updateVisit ||
              row.type == OutboxOpType.commitVisit) {
            await _adoptServerVisit(db, row, serverRecord);
          }
        }
      }

      await unblockDependentOps(db, row.userId);
    });
  }

  /// Delegates `DUPLICATE_CHILD_NIK` link-existing resolution.
  static Future<void> resolveDuplicateChildNikLinkExisting(
    AppDatabase db, {
    required String operationId,
  }) => DuplicateConflictResolver.resolveDuplicateChildNikLinkExisting(
    db,
    operationId: operationId,
  );

  /// Delegates `DUPLICATE_CHILD_NIK` edit-NIK resolution.
  static Future<void> resolveDuplicateChildNikEditNik(
    AppDatabase db, {
    required String operationId,
    required String newNik,
  }) => DuplicateConflictResolver.resolveDuplicateChildNikEditNik(
    db,
    operationId: operationId,
    newNik: newNik,
  );

  /// Delegates `DUPLICATE_GUARDIAN_NIK` link-existing resolution.
  static Future<void> resolveDuplicateGuardianNikLinkExisting(
    AppDatabase db, {
    required String operationId,
  }) => DuplicateConflictResolver.resolveDuplicateGuardianNikLinkExisting(
    db,
    operationId: operationId,
  );

  /// Delegates `DUPLICATE_GUARDIAN_NIK` edit-NIK resolution.
  static Future<void> resolveDuplicateGuardianNikEditNik(
    AppDatabase db, {
    required String operationId,
    required String newNik,
  }) => DuplicateConflictResolver.resolveDuplicateGuardianNikEditNik(
    db,
    operationId: operationId,
    newNik: newNik,
  );

  /// Delegates `DUPLICATE_IMMUNIZATION_DOSE` remove-doses resolution.
  static Future<void> resolveDuplicateDoseRemove(
    AppDatabase db, {
    required String operationId,
    required List<int> indicesToRemove,
  }) => DuplicateConflictResolver.resolveDuplicateDoseRemove(
    db,
    operationId: operationId,
    indicesToRemove: indicesToRemove,
  );

  /// Delegates `DUPLICATE_IMMUNIZATION_DOSE` override resolution.
  static Future<void> resolveDuplicateDoseOverride(
    AppDatabase db, {
    required String operationId,
    List<int>? indicesToOverride,
  }) => DuplicateConflictResolver.resolveDuplicateDoseOverride(
    db,
    operationId: operationId,
    indicesToOverride: indicesToOverride,
  );

  static Future<SyncOutboxData> requireOutboxRow(
    AppDatabase db,
    String operationId,
  ) async {
    final row = await (db.select(
      db.syncOutbox,
    )..where((t) => t.operationId.equals(operationId))).getSingleOrNull();
    if (row == null) {
      throw StateError('Outbox operation $operationId not found');
    }
    return row;
  }

  static Future<void> resubmitOutboxRow(
    AppDatabase db,
    SyncOutboxData row, {
    Map<String, dynamic>? payload,
    int? baseVersion,
  }) async {
    final newOperationId = UuidUtils.v4();
    await (db.update(db.syncOutbox)..where((t) => t.seq.equals(row.seq))).write(
      SyncOutboxCompanion(
        operationId: Value(newOperationId),
        payloadJson: payload != null
            ? Value(jsonEncode(payload))
            : const Value.absent(),
        baseVersion: baseVersion != null
            ? Value(baseVersion)
            : const Value.absent(),
        status: const Value(OutboxStatus.pending),
        errorCode: const Value(null),
        errorMessage: const Value(null),
        serverRecordJson: const Value(null),
        existingImmunizationsJson: const Value(null),
        nextRetryAt: const Value(null),
      ),
    );
  }

  static Future<void> unblockDependentOps(AppDatabase db, String userId) async {
    final blockingRows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  t.userId.equals(userId) &
                  (t.status.equals(OutboxStatus.conflict) |
                      t.status.equals(OutboxStatus.rejected)),
            ))
            .get();

    final blockedIds = <String>{};
    for (final row in blockingRows) {
      if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
        blockedIds.add(row.targetClientId!);
      }
      if (row.targetServerId != null && row.targetServerId!.isNotEmpty) {
        blockedIds.add(row.targetServerId!);
      }
      final payload = decodeJsonMap(row.payloadJson);
      if (payload != null) {
        final childClientId = payload['childClientId'];
        if (childClientId is String && childClientId.isNotEmpty) {
          blockedIds.add(childClientId);
        }
        final visitClientId = payload['visitClientId'];
        if (visitClientId is String && visitClientId.isNotEmpty) {
          blockedIds.add(visitClientId);
        }
      }
    }

    final depRows =
        await (db.select(db.syncOutbox)
              ..where(
                (t) =>
                    t.userId.equals(userId) &
                    t.status.equals(OutboxStatus.dependencyFailed),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.seq)]))
            .get();

    for (final dep in depRows) {
      if (_referencesAnyId(dep, blockedIds)) {
        if (dep.targetClientId != null && dep.targetClientId!.isNotEmpty) {
          blockedIds.add(dep.targetClientId!);
        }
        if (dep.targetServerId != null && dep.targetServerId!.isNotEmpty) {
          blockedIds.add(dep.targetServerId!);
        }
        continue;
      }

      await (db.update(
        db.syncOutbox,
      )..where((t) => t.seq.equals(dep.seq))).write(
        const SyncOutboxCompanion(
          status: Value(OutboxStatus.pending),
          errorCode: Value(null),
          errorMessage: Value(null),
          nextRetryAt: Value(null),
        ),
      );
    }
  }

  static bool _referencesAnyId(SyncOutboxData row, Set<String> ids) {
    if (ids.isEmpty) return false;
    if (row.targetClientId != null && ids.contains(row.targetClientId)) {
      return true;
    }
    if (row.targetServerId != null && ids.contains(row.targetServerId)) {
      return true;
    }
    final payload = decodeJsonMap(row.payloadJson);
    if (payload == null) return false;
    for (final key in const [
      'childClientId',
      'visitClientId',
      'childId',
      'visitId',
    ]) {
      final ref = payload[key];
      if (ref is String && ids.contains(ref)) {
        return true;
      }
    }
    return false;
  }

  static Future<void> _propagateBaseVersion(
    AppDatabase db,
    SyncOutboxData sourceRow,
    int version,
  ) async {
    final hasClientId =
        sourceRow.targetClientId != null &&
        sourceRow.targetClientId!.isNotEmpty;
    final hasServerId =
        sourceRow.targetServerId != null &&
        sourceRow.targetServerId!.isNotEmpty;
    if (!hasClientId && !hasServerId) return;

    await (db.update(db.syncOutbox)..where(
          (t) =>
              t.seq.equals(sourceRow.seq).not() &
              t.status.isIn(const [
                OutboxStatus.pending,
                OutboxStatus.dependencyFailed,
                OutboxStatus.conflict,
              ]) &
              ((hasClientId
                      ? t.targetClientId.equals(sourceRow.targetClientId!)
                      : const Constant(false)) |
                  (hasServerId
                      ? t.targetServerId.equals(sourceRow.targetServerId!)
                      : const Constant(false))),
        ))
        .write(SyncOutboxCompanion(baseVersion: Value(version)));
  }

  static Future<void> _rejectDependentOpsForDiscardedParent(
    AppDatabase db, {
    required String userId,
    String? discardedChildClientId,
    Set<String> discardedVisitClientIds = const {},
  }) async {
    final ids = <String>{
      if (discardedChildClientId != null && discardedChildClientId.isNotEmpty)
        discardedChildClientId,
      ...discardedVisitClientIds,
    };
    if (ids.isEmpty) return;

    final userOps =
        await (db.select(db.syncOutbox)
              ..where((t) => t.userId.equals(userId))
              ..orderBy([(t) => OrderingTerm.asc(t.seq)]))
            .get();
    for (final op in userOps) {
      if (_referencesAnyId(op, ids)) {
        if (op.targetClientId != null && op.targetClientId!.isNotEmpty) {
          ids.add(op.targetClientId!);
        }
        await (db.update(
          db.syncOutbox,
        )..where((t) => t.seq.equals(op.seq))).write(
          const SyncOutboxCompanion(
            status: Value(OutboxStatus.rejected),
            errorCode: Value('PARENT_DISCARDED'),
            errorMessage: Value('Parent record creation was discarded'),
            nextRetryAt: Value(null),
          ),
        );
      }
    }
  }

  static Map<String, dynamic>? decodeJsonMap(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  static List<Map<String, dynamic>> decodeJsonList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return const [];
  }

  static Future<void> _updateCachedRecordFromMergedPayload(
    AppDatabase db, {
    required SyncOutboxData row,
    required Map<String, dynamic> updatedPayload,
    required int serverVersion,
  }) async {
    if (row.type == OutboxOpType.updateChild) {
      final existing = await _findCachedChild(db, row);
      if (existing == null) return;
      final rawMap = decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
      rawMap.addAll(updatedPayload);
      rawMap['version'] = serverVersion;
      final wilayahId = updatedPayload['wilayahId'] as String?;
      if (wilayahId != null && wilayahId.isNotEmpty) {
        final wilayah = await (db.select(
          db.cachedWilayah,
        )..where((t) => t.id.equals(wilayahId))).getSingleOrNull();
        if (wilayah != null) {
          rawMap['wilayah'] = {'id': wilayah.id, 'name': wilayah.name};
        }
      }
      final nextName =
          (updatedPayload['name'] as String?) ??
          (updatedPayload['fullName'] as String?) ??
          existing.fullName;
      await (db.update(
        db.cachedChildren,
      )..where((t) => t.localId.equals(existing.localId))).write(
        CachedChildrenCompanion(
          fullName: Value(nextName),
          nik: Value((updatedPayload['nik'] as String?) ?? existing.nik),
          wilayahId: Value(wilayahId ?? existing.wilayahId),
          version: Value(serverVersion),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
    } else if (row.type == OutboxOpType.updateVisit) {
      final existing = await _findCachedVisit(db, row);
      if (existing == null) return;
      final rawMap = decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
      // Only merge scalar DTO-compatible fields; immunizations/growth/kipi in
      // update_visit payloads are request input shapes, not full DTOs.
      if (updatedPayload['visitDate'] is String) {
        rawMap['visitDate'] = updatedPayload['visitDate'];
      }
      if (updatedPayload['clearTemperature'] == true) {
        rawMap.remove('temperature');
      } else if (updatedPayload.containsKey('temperature')) {
        rawMap['temperature'] = updatedPayload['temperature'];
      }
      rawMap['version'] = serverVersion;
      await (db.update(
        db.cachedVisits,
      )..where((t) => t.localId.equals(existing.localId))).write(
        CachedVisitsCompanion(
          visitDate: Value(
            (updatedPayload['visitDate'] as String?) ?? existing.visitDate,
          ),
          version: Value(serverVersion),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
    } else if (row.type == OutboxOpType.commitVisit) {
      final existing = await _findCachedVisit(db, row);
      if (existing == null) return;
      final rawMap = decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
      rawMap['status'] = 'COMMITTED';
      rawMap['version'] = serverVersion;
      await (db.update(
        db.cachedVisits,
      )..where((t) => t.localId.equals(existing.localId))).write(
        CachedVisitsCompanion(
          status: const Value('COMMITTED'),
          version: Value(serverVersion),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
    }
  }

  static Future<void> _adoptServerChild(
    AppDatabase db,
    SyncOutboxData row,
    Map<String, dynamic> serverRecord,
  ) async {
    final existing = await _findCachedChild(db, row);
    if (existing == null) return;
    final rawMap = decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
    rawMap.addAll(serverRecord);
    final wilayahMap = serverRecord['wilayah'] as Map<String, dynamic>?;
    await (db.update(
      db.cachedChildren,
    )..where((t) => t.localId.equals(existing.localId))).write(
      CachedChildrenCompanion(
        serverId: Value((serverRecord['id'] as String?) ?? existing.serverId),
        fullName: Value(
          (serverRecord['fullName'] as String?) ??
              (serverRecord['name'] as String?) ??
              existing.fullName,
        ),
        nik: Value((serverRecord['nik'] as String?) ?? existing.nik),
        wilayahId: Value(
          (serverRecord['wilayahId'] as String?) ??
              (wilayahMap?['id'] as String?) ??
              existing.wilayahId,
        ),
        version: Value(
          (serverRecord['version'] as num?)?.toInt() ?? existing.version,
        ),
        rawJson: Value(jsonEncode(rawMap)),
      ),
    );
  }

  static Future<void> _adoptServerVisit(
    AppDatabase db,
    SyncOutboxData row,
    Map<String, dynamic> serverRecord,
  ) async {
    final existing = await _findCachedVisit(db, row);
    if (existing == null) return;
    final rawMap = decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
    rawMap.addAll(serverRecord);
    await (db.update(
      db.cachedVisits,
    )..where((t) => t.localId.equals(existing.localId))).write(
      CachedVisitsCompanion(
        serverId: Value((serverRecord['id'] as String?) ?? existing.serverId),
        facilityId: Value(
          (serverRecord['facilityId'] as String?) ?? existing.facilityId,
        ),
        visitDate: Value(
          (serverRecord['visitDate'] as String?) ?? existing.visitDate,
        ),
        status: Value((serverRecord['status'] as String?) ?? existing.status),
        version: Value(
          (serverRecord['version'] as num?)?.toInt() ?? existing.version,
        ),
        rawJson: Value(jsonEncode(rawMap)),
      ),
    );
  }

  static Future<CachedChildrenData?> _findCachedChild(
    AppDatabase db,
    SyncOutboxData row,
  ) {
    return (db.select(db.cachedChildren)..where(
          (t) =>
              (row.targetClientId != null
                  ? t.clientId.equals(row.targetClientId!)
                  : const Constant(false)) |
              (row.targetServerId != null
                  ? t.serverId.equals(row.targetServerId!)
                  : const Constant(false)),
        ))
        .getSingleOrNull();
  }

  static Future<CachedVisit?> _findCachedVisit(
    AppDatabase db,
    SyncOutboxData row,
  ) {
    return (db.select(db.cachedVisits)..where(
          (t) =>
              (row.targetClientId != null
                  ? t.clientId.equals(row.targetClientId!)
                  : const Constant(false)) |
              (row.targetServerId != null
                  ? t.serverId.equals(row.targetServerId!)
                  : const Constant(false)),
        ))
        .getSingleOrNull();
  }
}
