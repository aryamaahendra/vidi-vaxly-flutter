import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/app_database.dart';
import 'sync_constants.dart';

/// Applies `POST /api/v1/sync/push` per-operation results to Drift tables,
/// remapping `clientId` -> `serverId` and auto-reconciling committed visits.
class SyncPushResultProcessor {
  const SyncPushResultProcessor._();

  /// Applies [results] for [batch] inside a single Drift transaction.
  ///
  /// Returns `true` if any `update_visit` was auto-reconciled after
  /// `VISIT_ALREADY_COMMITTED`.
  static Future<bool> processResults(
    AppDatabase db,
    List<SyncOutboxData> batch,
    List<Map<String, dynamic>> results,
  ) async {
    final byOpId = {for (final r in batch) r.operationId: r};
    var autoReconciledVisit = false;
    final handledOpIds = <String>{};

    await db.transaction(() async {
      for (final res in results) {
        final opId = res['operationId'] as String?;
        if (opId == null) continue;
        final row = byOpId[opId];
        if (row == null) continue;
        handledOpIds.add(opId);

        final status = res['status'] as String? ?? '';
        if (status == 'applied' || status == 'duplicate') {
          await _applyOutboxSuccess(db, row, res);
          await (db.delete(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(opId))).go();
        } else if (status == OutboxStatus.dependencyFailed) {
          final error = res['error'] as Map<String, dynamic>?;
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(opId))).write(
            SyncOutboxCompanion(
              status: const Value(OutboxStatus.dependencyFailed),
              errorCode: Value(error?['code'] as String?),
              errorMessage: Value(error?['message'] as String?),
            ),
          );
        } else if (status == OutboxStatus.conflict ||
            status == OutboxStatus.rejected) {
          final error = res['error'] as Map<String, dynamic>?;
          final errorCode = error?['code'] as String?;
          if ((row.type == OutboxOpType.updateVisit ||
                  row.type == OutboxOpType.commitVisit) &&
              errorCode == SyncErrorCode.visitAlreadyCommitted) {
            await _reconcileAlreadyCommittedVisit(
              db,
              row,
              error?['serverRecord'] as Map<String, dynamic>?,
            );
            await (db.delete(
              db.syncOutbox,
            )..where((t) => t.operationId.equals(opId))).go();
            autoReconciledVisit = true;
            continue;
          }
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(opId))).write(
            SyncOutboxCompanion(
              status: Value(status),
              errorCode: Value(errorCode),
              errorMessage: Value(error?['message'] as String?),
              serverRecordJson: Value(
                error?['serverRecord'] != null
                    ? jsonEncode(error!['serverRecord'])
                    : null,
              ),
              existingImmunizationsJson: Value(
                error?['existingImmunizations'] != null
                    ? jsonEncode(error!['existingImmunizations'])
                    : null,
              ),
            ),
          );
        } else {
          // Unknown status: return to pending so it never remains stuck in_flight.
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(opId))).write(
            const SyncOutboxCompanion(status: Value(OutboxStatus.pending)),
          );
        }
      }

      // Revert any batch items omitted by the server response back to pending.
      for (final row in batch) {
        if (!handledOpIds.contains(row.operationId)) {
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(row.operationId))).write(
            const SyncOutboxCompanion(status: Value(OutboxStatus.pending)),
          );
        }
      }
    });

    return autoReconciledVisit;
  }

  static Future<void> _reconcileAlreadyCommittedVisit(
    AppDatabase db,
    SyncOutboxData row,
    Map<String, dynamic>? serverRecord,
  ) async {
    final clientId = row.targetClientId;
    final existing =
        await (db.select(db.cachedVisits)..where(
              (t) =>
                  (clientId != null
                      ? t.clientId.equals(clientId)
                      : const Constant(false)) |
                  (row.targetServerId != null
                      ? t.serverId.equals(row.targetServerId!)
                      : const Constant(false)),
            ))
            .getSingleOrNull();
    if (existing == null) return;

    final rawMap = Map<String, dynamic>.from(
      jsonDecode(existing.rawJson) as Map<String, dynamic>,
    );
    if (serverRecord != null) {
      rawMap.addAll(serverRecord);
    }
    rawMap['status'] = 'COMMITTED';

    await (db.update(
      db.cachedVisits,
    )..where((t) => t.localId.equals(existing.localId))).write(
      CachedVisitsCompanion(
        serverId: Value((serverRecord?['id'] as String?) ?? existing.serverId),
        version: Value((serverRecord?['version'] as int?) ?? existing.version),
        status: const Value('COMMITTED'),
        rawJson: Value(jsonEncode(rawMap)),
      ),
    );
  }

  static Future<void> _applyOutboxSuccess(
    AppDatabase db,
    SyncOutboxData row,
    Map<String, dynamic> res,
  ) async {
    final serverId = res['serverId'] as String?;
    final medicalRecordId = res['medicalRecordId'] as String?;
    final version = res['version'] as int?;
    final serverRecord = res['serverRecord'] as Map<String, dynamic>?;

    if (row.type == OutboxOpType.createChild ||
        row.type == OutboxOpType.updateChild) {
      await _applyChildSuccess(
        db,
        row,
        serverId: serverId,
        medicalRecordId: medicalRecordId,
        version: version,
        serverRecord: serverRecord,
      );
    } else if (row.type == OutboxOpType.createVisit ||
        row.type == OutboxOpType.updateVisit ||
        row.type == OutboxOpType.commitVisit) {
      final immIdMap =
          (res['immunizationIdMap'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v.toString()),
          ) ??
          const <String, String>{};
      await _applyVisitSuccess(
        db,
        row,
        serverId: serverId,
        version: version,
        serverRecord: serverRecord,
        immIdMap: immIdMap,
      );
    }
  }

  static Future<void> _applyChildSuccess(
    AppDatabase db,
    SyncOutboxData row, {
    required String? serverId,
    required String? medicalRecordId,
    required int? version,
    required Map<String, dynamic>? serverRecord,
  }) async {
    final clientId = row.targetClientId;
    final existing =
        await (db.select(db.cachedChildren)..where(
              (t) =>
                  (clientId != null
                      ? t.clientId.equals(clientId)
                      : const Constant(false)) |
                  (row.targetServerId != null
                      ? t.serverId.equals(row.targetServerId!)
                      : const Constant(false)),
            ))
            .getSingleOrNull();

    if (existing != null) {
      final rawMap = Map<String, dynamic>.from(
        jsonDecode(existing.rawJson) as Map<String, dynamic>,
      );
      if (serverRecord != null) rawMap.addAll(serverRecord);
      if (serverId != null) rawMap['id'] = serverId;
      if (medicalRecordId != null) rawMap['medicalRecordId'] = medicalRecordId;
      if (version != null) rawMap['version'] = version;
      rawMap['isProvisional'] = false;

      await (db.update(
        db.cachedChildren,
      )..where((t) => t.localId.equals(existing.localId))).write(
        CachedChildrenCompanion(
          serverId: Value(serverId ?? existing.serverId),
          medicalRecordId: Value(medicalRecordId ?? existing.medicalRecordId),
          version: Value(version ?? existing.version),
          isProvisional: const Value(false),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
    }

    if (clientId != null && serverId != null) {
      await (db.update(db.syncOutbox)
            ..where((t) => t.targetClientId.equals(clientId)))
          .write(SyncOutboxCompanion(targetServerId: Value(serverId)));

      final affectedVisits = await (db.select(
        db.cachedVisits,
      )..where((t) => t.childClientId.equals(clientId))).get();
      for (final visit in affectedVisits) {
        final visitRaw = _tryDecodeMap(visit.rawJson);
        if (visitRaw != null) {
          visitRaw['childId'] = serverId;
          final imms = visitRaw['immunizations'];
          if (imms is List) {
            visitRaw['immunizations'] = imms.map((e) {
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
            rawJson: visitRaw != null
                ? Value(jsonEncode(visitRaw))
                : const Value.absent(),
          ),
        );
      }

      final queuedOps = await db.select(db.syncOutbox).get();
      for (final op in queuedOps) {
        if (op.operationId == row.operationId) continue;
        final payload = _tryDecodeMap(op.payloadJson);
        if (payload != null && payload['childClientId'] == clientId) {
          payload.remove('childClientId');
          payload['childId'] = serverId;
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(op.operationId))).write(
            SyncOutboxCompanion(payloadJson: Value(jsonEncode(payload))),
          );
        }
      }
    }

    if (version != null) {
      await _propagateBaseVersion(
        db,
        excludeOperationId: row.operationId,
        targetClientId: clientId,
        targetServerId: serverId ?? row.targetServerId,
        version: version,
      );
    }
  }

  static Future<void> _applyVisitSuccess(
    AppDatabase db,
    SyncOutboxData row, {
    required String? serverId,
    required int? version,
    required Map<String, dynamic>? serverRecord,
    required Map<String, String> immIdMap,
  }) async {
    final clientId = row.targetClientId;
    final existing =
        await (db.select(db.cachedVisits)..where(
              (t) =>
                  (clientId != null
                      ? t.clientId.equals(clientId)
                      : const Constant(false)) |
                  (row.targetServerId != null
                      ? t.serverId.equals(row.targetServerId!)
                      : const Constant(false)),
            ))
            .getSingleOrNull();

    if (existing != null) {
      final rawMap = Map<String, dynamic>.from(
        jsonDecode(existing.rawJson) as Map<String, dynamic>,
      );
      if (serverRecord != null) rawMap.addAll(serverRecord);
      if (serverId != null) rawMap['id'] = serverId;
      if (version != null) rawMap['version'] = version;
      if (row.type == OutboxOpType.commitVisit) {
        rawMap['status'] = 'COMMITTED';
      }

      if (serverId != null || immIdMap.isNotEmpty) {
        final imms = rawMap['immunizations'];
        if (imms is List) {
          rawMap['immunizations'] = imms.map((e) {
            if (e is Map<String, dynamic>) {
              final updated = Map<String, dynamic>.from(e);
              if (serverId != null) {
                updated['visitId'] = serverId;
              }
              final oldId = updated['id'] as String?;
              if (oldId != null && immIdMap.containsKey(oldId)) {
                updated['id'] = immIdMap[oldId];
              }
              return updated;
            }
            return e;
          }).toList();
        }
        final growth = rawMap['growthMeasurement'];
        if (serverId != null && growth is Map<String, dynamic>) {
          rawMap['growthMeasurement'] = {...growth, 'visitId': serverId};
        }
        final kipis = rawMap['kipiReports'];
        if (kipis is List) {
          rawMap['kipiReports'] = kipis.map((e) {
            if (e is Map<String, dynamic>) {
              final updated = Map<String, dynamic>.from(e);
              if (serverId != null) {
                updated['visitId'] = serverId;
              }
              final oldImmId = updated['immunizationRecordId'] as String?;
              if (oldImmId != null && immIdMap.containsKey(oldImmId)) {
                updated['immunizationRecordId'] = immIdMap[oldImmId];
              }
              final immRecord = updated['immunizationRecord'];
              if (immRecord is Map<String, dynamic>) {
                final recId = immRecord['id'] as String?;
                final mappedId =
                    (recId != null ? immIdMap[recId] : null) ??
                    (oldImmId != null ? immIdMap[oldImmId] : null);
                if (mappedId != null) {
                  updated['immunizationRecord'] = {
                    ...immRecord,
                    'id': mappedId,
                  };
                }
              }
              return updated;
            }
            return e;
          }).toList();
        }
      }

      final nextStatus =
          (rawMap['status'] as String?) ?? existing.status ?? 'UNCOMMITTED';

      await (db.update(
        db.cachedVisits,
      )..where((t) => t.localId.equals(existing.localId))).write(
        CachedVisitsCompanion(
          serverId: Value(serverId ?? existing.serverId),
          version: Value(version ?? existing.version),
          status: Value(nextStatus),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
    }

    if (clientId != null && serverId != null) {
      await (db.update(db.syncOutbox)
            ..where((t) => t.targetClientId.equals(clientId)))
          .write(SyncOutboxCompanion(targetServerId: Value(serverId)));
    }

    if ((clientId != null && serverId != null) || immIdMap.isNotEmpty) {
      final queuedOps = await db.select(db.syncOutbox).get();
      for (final op in queuedOps) {
        if (op.operationId == row.operationId) continue;
        final payload = _tryDecodeMap(op.payloadJson);
        if (payload == null) continue;
        var changed = false;

        if (clientId != null &&
            serverId != null &&
            payload['visitClientId'] == clientId) {
          payload.remove('visitClientId');
          payload['visitId'] = serverId;
          changed = true;
        }

        if (immIdMap.isNotEmpty && payload['kipiReports'] is List) {
          final kipis = (payload['kipiReports'] as List).map((e) {
            if (e is Map<String, dynamic>) {
              final immClientId = e['immunizationClientId'] as String?;
              if (immClientId != null && immIdMap.containsKey(immClientId)) {
                changed = true;
                final updated = Map<String, dynamic>.from(e);
                updated.remove('immunizationClientId');
                updated['immunizationRecordId'] = immIdMap[immClientId];
                return updated;
              }
            }
            return e;
          }).toList();
          if (changed) {
            payload['kipiReports'] = kipis;
          }
        }

        if (changed) {
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(op.operationId))).write(
            SyncOutboxCompanion(payloadJson: Value(jsonEncode(payload))),
          );
        }
      }
    }

    if (version != null) {
      await _propagateBaseVersion(
        db,
        excludeOperationId: row.operationId,
        targetClientId: clientId,
        targetServerId: serverId ?? row.targetServerId,
        version: version,
      );
    }
  }

  static Future<void> _propagateBaseVersion(
    AppDatabase db, {
    required String excludeOperationId,
    required String? targetClientId,
    required String? targetServerId,
    required int version,
  }) async {
    if ((targetClientId == null || targetClientId.isEmpty) &&
        (targetServerId == null || targetServerId.isEmpty)) {
      return;
    }
    await (db.update(db.syncOutbox)..where(
          (t) =>
              t.operationId.equals(excludeOperationId).not() &
              t.status.isIn(const [
                OutboxStatus.pending,
                OutboxStatus.dependencyFailed,
                OutboxStatus.conflict,
              ]) &
              ((targetClientId != null && targetClientId.isNotEmpty
                      ? t.targetClientId.equals(targetClientId)
                      : const Constant(false)) |
                  (targetServerId != null && targetServerId.isNotEmpty
                      ? t.targetServerId.equals(targetServerId)
                      : const Constant(false))),
        ))
        .write(SyncOutboxCompanion(baseVersion: Value(version)));
  }

  static Map<String, dynamic>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }
}
