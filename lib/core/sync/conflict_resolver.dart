import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import '../utils/uuid_utils.dart';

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
      final row = await _requireOutboxRow(db, operationId);
      await _updateCachedRecordFromMergedPayload(
        db,
        row: row,
        updatedPayload: updatedPayload,
        serverVersion: serverVersion,
      );
      await _resubmitOutboxRow(
        db,
        row,
        payload: updatedPayload,
        baseVersion: serverVersion,
      );
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Discards the conflicted local edit, adopts `serverRecordJson` into the
  /// local cache when available, and unblocks downstream operations.
  static Future<void> resolveVersionConflictDiscardLocal(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final serverRecord = _decodeJsonMap(row.serverRecordJson);
      if (serverRecord != null) {
        if (row.type == 'update_child') {
          await _adoptServerChild(db, row, serverRecord);
        } else if (row.type == 'update_visit' || row.type == 'commit_visit') {
          await _adoptServerVisit(db, row, serverRecord);
        }
      }
      await (db.delete(
        db.syncOutbox,
      )..where((t) => t.seq.equals(row.seq))).go();
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Atomically discards a duplicate `create_child`, removes the Provisional
  /// Child, upserts the existing server Child, rewires all queued downstream
  /// operations and cached visits from `childClientId` to `serverRecord.id`,
  /// and unblocks `dependency_failed` operations.
  static Future<void> resolveDuplicateChildNikLinkExisting(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final serverRecord = _decodeJsonMap(row.serverRecordJson);
      if (serverRecord == null) {
        throw StateError('Missing serverRecord for DUPLICATE_CHILD_NIK');
      }
      final serverId = serverRecord['id'] as String?;
      if (serverId == null || serverId.isEmpty) {
        throw StateError('Missing serverRecord.id for DUPLICATE_CHILD_NIK');
      }
      final childClientId = row.targetClientId;

      // 1. Discard the duplicate create_child outbox row.
      await (db.delete(
        db.syncOutbox,
      )..where((t) => t.seq.equals(row.seq))).go();

      // 2. Remove the Provisional Child if present.
      if (childClientId != null && childClientId.isNotEmpty) {
        await (db.delete(db.cachedChildren)..where(
              (t) =>
                  t.clientId.equals(childClientId) |
                  t.localId.equals(childClientId),
            ))
            .go();
      }

      // 3. Upsert the existing server Child into local cache.
      final wilayahMap = serverRecord['wilayah'] as Map<String, dynamic>?;
      await db
          .into(db.cachedChildren)
          .insertOnConflictUpdate(
            CachedChildrenCompanion.insert(
              localId: serverId,
              serverId: Value(serverId),
              clientId: Value(serverRecord['clientId'] as String?),
              medicalRecordId: Value(
                serverRecord['medicalRecordId'] as String?,
              ),
              nik: Value(serverRecord['nik'] as String?),
              fullName:
                  (serverRecord['fullName'] as String?) ??
                  (serverRecord['name'] as String?) ??
                  '',
              wilayahId: Value(
                (serverRecord['wilayahId'] as String?) ??
                    (wilayahMap?['id'] as String?),
              ),
              version: Value((serverRecord['version'] as num?)?.toInt() ?? 1),
              isProvisional: const Value(false),
              rawJson: jsonEncode(serverRecord),
            ),
          );

      // 4. Rewire cached visits and queued outbox operations from childClientId -> serverId.
      if (childClientId != null && childClientId.isNotEmpty) {
        final affectedVisits = await (db.select(
          db.cachedVisits,
        )..where((t) => t.childClientId.equals(childClientId))).get();
        for (final visit in affectedVisits) {
          final rawMap = _decodeJsonMap(visit.rawJson);
          if (rawMap != null) {
            rawMap['childId'] = serverId;
          }
          await (db.update(
            db.cachedVisits,
          )..where((t) => t.localId.equals(visit.localId))).write(
            CachedVisitsCompanion(
              childServerId: Value(serverId),
              childClientId: const Value(null),
              rawJson: rawMap != null
                  ? Value(jsonEncode(rawMap))
                  : const Value.absent(),
            ),
          );
        }

        final queuedOps = await (db.select(
          db.syncOutbox,
        )..where((t) => t.userId.equals(row.userId))).get();
        for (final op in queuedOps) {
          if (op.type == 'update_child' && op.targetClientId == childClientId) {
            await (db.update(
              db.syncOutbox,
            )..where((t) => t.seq.equals(op.seq))).write(
              SyncOutboxCompanion(
                targetServerId: Value(serverId),
                targetClientId: const Value(null),
                status: op.status == 'dependency_failed'
                    ? const Value('pending')
                    : const Value.absent(),
                errorCode: op.status == 'dependency_failed'
                    ? const Value(null)
                    : const Value.absent(),
                errorMessage: op.status == 'dependency_failed'
                    ? const Value(null)
                    : const Value.absent(),
                nextRetryAt: op.status == 'dependency_failed'
                    ? const Value(null)
                    : const Value.absent(),
              ),
            );
            continue;
          }

          final payload = _decodeJsonMap(op.payloadJson);
          if (payload != null && payload['childClientId'] == childClientId) {
            payload.remove('childClientId');
            payload['childId'] = serverId;
            await (db.update(
              db.syncOutbox,
            )..where((t) => t.seq.equals(op.seq))).write(
              SyncOutboxCompanion(
                payloadJson: Value(jsonEncode(payload)),
                status: op.status == 'dependency_failed'
                    ? const Value('pending')
                    : const Value.absent(),
                errorCode: op.status == 'dependency_failed'
                    ? const Value(null)
                    : const Value.absent(),
                errorMessage: op.status == 'dependency_failed'
                    ? const Value(null)
                    : const Value.absent(),
                nextRetryAt: op.status == 'dependency_failed'
                    ? const Value(null)
                    : const Value.absent(),
              ),
            );
          }
        }
      }

      // 5. Unblock any remaining dependency_failed operations for this user.
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Updates the child NIK on a conflicted `create_child` operation, assigns a
  /// new `operationId`, and unblocks downstream operations.
  static Future<void> resolveDuplicateChildNikEditNik(
    AppDatabase db, {
    required String operationId,
    required String newNik,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final payload = _decodeJsonMap(row.payloadJson) ?? <String, dynamic>{};
      final trimmed = newNik.trim();
      if (trimmed.isEmpty) {
        payload.remove('nik');
      } else {
        payload['nik'] = trimmed;
      }

      if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
        final existing =
            await (db.select(db.cachedChildren)..where(
                  (t) =>
                      t.clientId.equals(row.targetClientId!) |
                      t.localId.equals(row.targetClientId!),
                ))
                .getSingleOrNull();
        if (existing != null) {
          final rawMap =
              _decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
          if (trimmed.isEmpty) {
            rawMap.remove('nik');
          } else {
            rawMap['nik'] = trimmed;
          }
          await (db.update(
            db.cachedChildren,
          )..where((t) => t.localId.equals(existing.localId))).write(
            CachedChildrenCompanion(
              nik: Value(trimmed.isEmpty ? null : trimmed),
              rawJson: Value(jsonEncode(rawMap)),
            ),
          );
        }
      }

      await _resubmitOutboxRow(db, row, payload: payload);
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Links the existing GuardianProfile from `serverRecord` on a conflicted
  /// `create_child` operation, assigns a new `operationId`, and unblocks
  /// downstream operations.
  static Future<void> resolveDuplicateGuardianNikLinkExisting(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final serverRecord = _decodeJsonMap(row.serverRecordJson);
      final guardianProfileId = serverRecord?['id'] as String?;
      if (guardianProfileId == null || guardianProfileId.isEmpty) {
        throw StateError('Missing serverRecord.id for DUPLICATE_GUARDIAN_NIK');
      }

      final payload = _decodeJsonMap(row.payloadJson) ?? <String, dynamic>{};
      final existingGuardian =
          (payload['guardian'] as Map<String, dynamic>?) ??
          const <String, dynamic>{};
      payload['guardian'] = <String, dynamic>{
        'relationshipType':
            (existingGuardian['relationshipType'] as String?) ?? 'MOTHER',
        'guardianProfileId': guardianProfileId,
      };
      payload.remove('guardianClientId');

      await _resubmitOutboxRow(db, row, payload: payload);
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Updates the guardian's NIK on a conflicted `create_child` operation,
  /// assigns a new `operationId`, and unblocks downstream operations.
  static Future<void> resolveDuplicateGuardianNikEditNik(
    AppDatabase db, {
    required String operationId,
    required String newNik,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final payload = _decodeJsonMap(row.payloadJson) ?? <String, dynamic>{};
      final guardian = Map<String, dynamic>.from(
        (payload['guardian'] as Map<String, dynamic>?) ??
            const <String, dynamic>{},
      );
      guardian.remove('guardianProfileId');
      final trimmed = newNik.trim();
      if (trimmed.isEmpty) {
        guardian.remove('nik');
      } else {
        guardian['nik'] = trimmed;
      }
      payload['guardian'] = guardian;

      await _resubmitOutboxRow(db, row, payload: payload);
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Removes the selected duplicate immunization doses from the visit payload,
  /// assigns a new `operationId`, and unblocks downstream operations.
  static Future<void> resolveDuplicateDoseRemove(
    AppDatabase db, {
    required String operationId,
    required List<int> indicesToRemove,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final payload = _decodeJsonMap(row.payloadJson) ?? <String, dynamic>{};
      final immunizations = List<dynamic>.from(
        (payload['immunizations'] as List<dynamic>?) ?? const [],
      );

      final removedClientIds = <String>{};
      final sortedIndices = indicesToRemove.toSet().toList()
        ..sort((a, b) => b.compareTo(a));
      for (final index in sortedIndices) {
        if (index < 0 || index >= immunizations.length) continue;
        final item = immunizations[index];
        if (item is Map<String, dynamic>) {
          final clientId = item['clientId'] as String?;
          if (clientId != null && clientId.isNotEmpty) {
            removedClientIds.add(clientId);
          }
        }
        immunizations.removeAt(index);
      }
      payload['immunizations'] = immunizations;

      if (removedClientIds.isNotEmpty && payload['kipiReports'] is List) {
        payload['kipiReports'] = (payload['kipiReports'] as List).where((e) {
          if (e is Map<String, dynamic>) {
            final refId = e['immunizationClientId'] as String?;
            if (refId != null && removedClientIds.contains(refId)) {
              return false;
            }
          }
          return true;
        }).toList();
      }

      await _resubmitOutboxRow(db, row, payload: payload);
      await _unblockDependentOps(db, row.userId);
    });
  }

  /// Marks duplicate immunization doses with `overrideDuplicate: true` (per
  /// the OpenAPI `V1SyncPushCreateVisitImmunization` wire contract), assigns a
  /// new `operationId`, and unblocks downstream operations.
  static Future<void> resolveDuplicateDoseOverride(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await _requireOutboxRow(db, operationId);
      final payload = _decodeJsonMap(row.payloadJson) ?? <String, dynamic>{};
      final immunizations = List<dynamic>.from(
        (payload['immunizations'] as List<dynamic>?) ?? const [],
      );

      final existingList = _decodeJsonList(row.existingImmunizationsJson);
      final existingDoseKeys = <String>{};
      for (final existing in existingList) {
        final dose = existing['doseNumber'];
        final vaccineId = existing['vaccineId'] as String?;
        if (vaccineId != null && dose != null) {
          existingDoseKeys.add('$vaccineId:$dose');
        }
      }

      var matchedAny = false;
      final updated = immunizations.map((item) {
        if (item is! Map<String, dynamic>) return item;
        final key = '${item['vaccineId']}:${item['doseNumber']}';
        if (existingDoseKeys.contains(key)) {
          matchedAny = true;
          return <String, dynamic>{...item, 'overrideDuplicate': true};
        }
        return item;
      }).toList();

      // If existingImmunizations did not carry vaccineId (e.g. only vaccineCode),
      // mark all immunizations in the conflicted visit with overrideDuplicate.
      payload['immunizations'] = matchedAny
          ? updated
          : immunizations.map((item) {
              if (item is Map<String, dynamic>) {
                return <String, dynamic>{...item, 'overrideDuplicate': true};
              }
              return item;
            }).toList();

      await _resubmitOutboxRow(db, row, payload: payload);
      await _unblockDependentOps(db, row.userId);
    });
  }

  static Future<SyncOutboxData> _requireOutboxRow(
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

  static Future<void> _resubmitOutboxRow(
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
        status: const Value('pending'),
        errorCode: const Value(null),
        errorMessage: const Value(null),
        serverRecordJson: const Value(null),
        existingImmunizationsJson: const Value(null),
        nextRetryAt: const Value(null),
      ),
    );
  }

  static Future<void> _unblockDependentOps(
    AppDatabase db,
    String userId,
  ) async {
    await (db.update(db.syncOutbox)..where(
          (t) => t.userId.equals(userId) & t.status.equals('dependency_failed'),
        ))
        .write(
          const SyncOutboxCompanion(
            status: Value('pending'),
            errorCode: Value(null),
            errorMessage: Value(null),
            nextRetryAt: Value(null),
          ),
        );
  }

  static Future<void> _updateCachedRecordFromMergedPayload(
    AppDatabase db, {
    required SyncOutboxData row,
    required Map<String, dynamic> updatedPayload,
    required int serverVersion,
  }) async {
    if (row.type == 'update_child') {
      final existing = await _findCachedChild(db, row);
      if (existing == null) return;
      final rawMap = _decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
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
    } else if (row.type == 'update_visit') {
      final existing = await _findCachedVisit(db, row);
      if (existing == null) return;
      final rawMap = _decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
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
    final rawMap = _decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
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
    final rawMap = _decodeJsonMap(existing.rawJson) ?? <String, dynamic>{};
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

  static Map<String, dynamic>? _decodeJsonMap(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  static List<Map<String, dynamic>> _decodeJsonList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return const [];
  }
}
