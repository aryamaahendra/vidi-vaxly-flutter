import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../utils/uuid_utils.dart';
import 'duplicate_conflict_resolver.dart';
import 'sync_constants.dart';

/// Transactional resolution handlers for Sync Outbox conflicts.
///
/// Each handler updates the local SQLite database and `sync_outbox` atomically,
/// rotates `operationId` when resubmitting, and unblocks `dependency_failed`
/// downstream operations.
class ConflictResolver {
  const ConflictResolver._();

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
  }) => DuplicateConflictResolver.resolveDuplicateDoseOverride(
    db,
    operationId: operationId,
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
    await (db.update(db.syncOutbox)..where(
          (t) =>
              t.userId.equals(userId) &
              t.status.equals(OutboxStatus.dependencyFailed),
        ))
        .write(
          const SyncOutboxCompanion(
            status: Value(OutboxStatus.pending),
            errorCode: Value(null),
            errorMessage: Value(null),
            nextRetryAt: Value(null),
          ),
        );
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
          wilayahId: Value(
            (updatedPayload['wilayahId'] as String?) ?? existing.wilayahId,
          ),
          version: Value(serverVersion),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
    } else if (row.type == OutboxOpType.updateVisit) {
      final existing = await _findCachedVisit(db, row);
      if (existing == null) return;
      final rawMap = decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
      rawMap.addAll(updatedPayload);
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
