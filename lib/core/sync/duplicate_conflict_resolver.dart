import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'conflict_resolver.dart';
import 'sync_constants.dart';

/// Transactional resolution handlers for duplicate-record Sync Outbox conflicts
/// (`DUPLICATE_CHILD_NIK`, `DUPLICATE_GUARDIAN_NIK`, `DUPLICATE_IMMUNIZATION_DOSE`).
class DuplicateConflictResolver {
  const DuplicateConflictResolver._();

  /// Atomically discards a duplicate `create_child`, removes the Provisional
  /// Child, upserts the existing server Child, rewires all queued downstream
  /// operations and cached visits from `childClientId` to `serverRecord.id`,
  /// and unblocks `dependency_failed` operations.
  static Future<void> resolveDuplicateChildNikLinkExisting(
    AppDatabase db, {
    required String operationId,
  }) async {
    await db.transaction(() async {
      final row = await ConflictResolver.requireOutboxRow(db, operationId);
      final serverRecord = ConflictResolver.decodeJsonMap(row.serverRecordJson);
      if (serverRecord == null) {
        throw StateError('Missing serverRecord for DUPLICATE_CHILD_NIK');
      }
      final serverId = serverRecord['id'] as String?;
      if (serverId == null || serverId.isEmpty) {
        throw StateError('Missing serverRecord.id for DUPLICATE_CHILD_NIK');
      }
      final childClientId = row.targetClientId;

      await (db.delete(
        db.syncOutbox,
      )..where((t) => t.seq.equals(row.seq))).go();

      if (childClientId != null && childClientId.isNotEmpty) {
        await (db.delete(db.cachedChildren)..where(
              (t) =>
                  t.clientId.equals(childClientId) |
                  t.localId.equals(childClientId),
            ))
            .go();
      }

      final wilayahMap = serverRecord['wilayah'] as Map<String, dynamic>?;
      final serverClientId = serverRecord['clientId'] as String?;
      final serverVersion = (serverRecord['version'] as num?)?.toInt();
      final existingMatches =
          await (db.select(db.cachedChildren)..where(
                (t) =>
                    t.serverId.equals(serverId) |
                    t.localId.equals(serverId) |
                    (serverClientId != null
                        ? t.clientId.equals(serverClientId)
                        : const Constant(false)),
              ))
              .get();
      final existingChild =
          existingMatches.where((r) => r.serverId == serverId).firstOrNull ??
          existingMatches.where((r) => r.localId == serverId).firstOrNull ??
          existingMatches.firstOrNull;
      if (existingMatches.length > 1 && existingChild != null) {
        final duplicateIds = existingMatches
            .where((r) => r.localId != existingChild.localId)
            .map((r) => r.localId)
            .toList();
        if (duplicateIds.isNotEmpty) {
          await (db.delete(
            db.cachedChildren,
          )..where((t) => t.localId.isIn(duplicateIds))).go();
        }
      }

      await db
          .into(db.cachedChildren)
          .insertOnConflictUpdate(
            CachedChildrenCompanion.insert(
              localId: existingChild?.localId ?? serverId,
              serverId: Value(serverId),
              clientId: Value(serverClientId ?? existingChild?.clientId),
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
              version: Value(serverVersion ?? 1),
              isProvisional: const Value(false),
              rawJson: jsonEncode(serverRecord),
            ),
          );

      if (childClientId != null && childClientId.isNotEmpty) {
        final affectedVisits = await (db.select(
          db.cachedVisits,
        )..where((t) => t.childClientId.equals(childClientId))).get();
        for (final visit in affectedVisits) {
          final rawMap = ConflictResolver.decodeJsonMap(visit.rawJson);
          if (rawMap != null) {
            rawMap['childId'] = serverId;
            final imms = rawMap['immunizations'];
            if (imms is List) {
              rawMap['immunizations'] = imms.map((e) {
                if (e is Map<String, dynamic>) {
                  return {...e, 'childId': serverId};
                }
                return e;
              }).toList();
            }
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
          if (op.type == OutboxOpType.updateChild &&
              op.targetClientId == childClientId) {
            await (db.update(
              db.syncOutbox,
            )..where((t) => t.seq.equals(op.seq))).write(
              _requeueIfDependencyFailed(
                op,
                targetServerId: Value(serverId),
                targetClientId: const Value(null),
                baseVersion: serverVersion != null
                    ? Value(serverVersion)
                    : const Value.absent(),
              ),
            );
            continue;
          }

          final payload = ConflictResolver.decodeJsonMap(op.payloadJson);
          if (payload != null && payload['childClientId'] == childClientId) {
            payload.remove('childClientId');
            payload['childId'] = serverId;
            await (db.update(
              db.syncOutbox,
            )..where((t) => t.seq.equals(op.seq))).write(
              _requeueIfDependencyFailed(
                op,
                payloadJson: Value(jsonEncode(payload)),
              ),
            );
          }
        }
      }

      await ConflictResolver.unblockDependentOps(db, row.userId);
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
      final row = await ConflictResolver.requireOutboxRow(db, operationId);
      final payload =
          ConflictResolver.decodeJsonMap(row.payloadJson) ??
          <String, dynamic>{};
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
              ConflictResolver.decodeJsonMap(existing.rawJson) ??
              <String, dynamic>{};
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

      await ConflictResolver.resubmitOutboxRow(db, row, payload: payload);
      await ConflictResolver.unblockDependentOps(db, row.userId);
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
      final row = await ConflictResolver.requireOutboxRow(db, operationId);
      final serverRecord = ConflictResolver.decodeJsonMap(row.serverRecordJson);
      final guardianProfileId = serverRecord?['id'] as String?;
      if (guardianProfileId == null || guardianProfileId.isEmpty) {
        throw StateError('Missing serverRecord.id for DUPLICATE_GUARDIAN_NIK');
      }

      final payload =
          ConflictResolver.decodeJsonMap(row.payloadJson) ??
          <String, dynamic>{};
      final existingGuardian =
          (payload['guardian'] as Map<String, dynamic>?) ??
          const <String, dynamic>{};
      payload['guardian'] = <String, dynamic>{
        'relationshipType':
            (existingGuardian['relationshipType'] as String?) ?? 'MOTHER',
        'guardianProfileId': guardianProfileId,
      };
      payload.remove('guardianClientId');

      await ConflictResolver.resubmitOutboxRow(db, row, payload: payload);
      await ConflictResolver.unblockDependentOps(db, row.userId);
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
      final row = await ConflictResolver.requireOutboxRow(db, operationId);
      final payload =
          ConflictResolver.decodeJsonMap(row.payloadJson) ??
          <String, dynamic>{};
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

      await ConflictResolver.resubmitOutboxRow(db, row, payload: payload);
      await ConflictResolver.unblockDependentOps(db, row.userId);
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
      final row = await ConflictResolver.requireOutboxRow(db, operationId);
      final payload =
          ConflictResolver.decodeJsonMap(row.payloadJson) ??
          <String, dynamic>{};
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

      await _removeDosesFromCachedVisit(db, row, removedClientIds);
      await ConflictResolver.resubmitOutboxRow(db, row, payload: payload);
      await ConflictResolver.unblockDependentOps(db, row.userId);
    });
  }

  /// Marks selected duplicate immunization doses with `overrideDuplicate: true`,
  /// assigns a new `operationId`, and unblocks downstream operations.
  ///
  /// When [indicesToOverride] is provided, only those exact payload indices are
  /// marked. Otherwise only exact `(vaccineId, doseNumber)` matches are marked;
  /// ambiguous requests never fall back to overriding every immunization.
  static Future<void> resolveDuplicateDoseOverride(
    AppDatabase db, {
    required String operationId,
    List<int>? indicesToOverride,
  }) async {
    await db.transaction(() async {
      final row = await ConflictResolver.requireOutboxRow(db, operationId);
      final payload =
          ConflictResolver.decodeJsonMap(row.payloadJson) ??
          <String, dynamic>{};
      final immunizations = List<dynamic>.from(
        (payload['immunizations'] as List<dynamic>?) ?? const [],
      );

      final existingList = ConflictResolver.decodeJsonList(
        row.existingImmunizationsJson,
      );
      final existingDoseKeys = <String>{};
      for (final existing in existingList) {
        final dose = existing['doseNumber'];
        final vaccineId = existing['vaccineId'] as String?;
        if (vaccineId != null && dose != null) {
          existingDoseKeys.add('$vaccineId:$dose');
        }
      }

      final explicitSet = indicesToOverride?.toSet();
      final updated = <dynamic>[];
      for (var i = 0; i < immunizations.length; i++) {
        final item = immunizations[i];
        if (item is! Map<String, dynamic>) {
          updated.add(item);
          continue;
        }
        final shouldOverride = explicitSet != null
            ? explicitSet.contains(i)
            : existingDoseKeys.contains(
                '${item['vaccineId']}:${item['doseNumber']}',
              );
        updated.add(
          shouldOverride
              ? <String, dynamic>{...item, 'overrideDuplicate': true}
              : item,
        );
      }

      payload['immunizations'] = updated;

      await ConflictResolver.resubmitOutboxRow(db, row, payload: payload);
      await ConflictResolver.unblockDependentOps(db, row.userId);
    });
  }

  static Future<void> _removeDosesFromCachedVisit(
    AppDatabase db,
    SyncOutboxData row,
    Set<String> removedClientIds,
  ) async {
    if (removedClientIds.isEmpty) return;
    final visit =
        await (db.select(db.cachedVisits)..where(
              (t) =>
                  (row.targetClientId != null
                      ? t.clientId.equals(row.targetClientId!)
                      : const Constant(false)) |
                  (row.targetServerId != null
                      ? t.serverId.equals(row.targetServerId!)
                      : const Constant(false)),
            ))
            .getSingleOrNull();
    if (visit == null) return;
    final rawMap = ConflictResolver.decodeJsonMap(visit.rawJson);
    if (rawMap == null) return;

    final imms = rawMap['immunizations'];
    if (imms is List) {
      rawMap['immunizations'] = imms.where((e) {
        if (e is Map<String, dynamic>) {
          final id = e['id'] as String?;
          final clientId = e['clientId'] as String?;
          if ((id != null && removedClientIds.contains(id)) ||
              (clientId != null && removedClientIds.contains(clientId))) {
            return false;
          }
        }
        return true;
      }).toList();
    }

    final kipis = rawMap['kipiReports'];
    if (kipis is List) {
      rawMap['kipiReports'] = kipis.where((e) {
        if (e is Map<String, dynamic>) {
          final immRecordId = e['immunizationRecordId'] as String?;
          final immClientId = e['immunizationClientId'] as String?;
          if ((immRecordId != null && removedClientIds.contains(immRecordId)) ||
              (immClientId != null && removedClientIds.contains(immClientId))) {
            return false;
          }
        }
        return true;
      }).toList();
    }

    await (db.update(db.cachedVisits)
          ..where((t) => t.localId.equals(visit.localId)))
        .write(CachedVisitsCompanion(rawJson: Value(jsonEncode(rawMap))));
  }

  static SyncOutboxCompanion _requeueIfDependencyFailed(
    SyncOutboxData op, {
    Value<String?> targetServerId = const Value.absent(),
    Value<String?> targetClientId = const Value.absent(),
    Value<int?> baseVersion = const Value.absent(),
    Value<String> payloadJson = const Value.absent(),
  }) {
    final reset = op.status == OutboxStatus.dependencyFailed;
    return SyncOutboxCompanion(
      targetServerId: targetServerId,
      targetClientId: targetClientId,
      baseVersion: baseVersion,
      payloadJson: payloadJson,
      status: reset ? const Value(OutboxStatus.pending) : const Value.absent(),
      errorCode: reset ? const Value(null) : const Value.absent(),
      errorMessage: reset ? const Value(null) : const Value.absent(),
      nextRetryAt: reset ? const Value(null) : const Value.absent(),
    );
  }
}
