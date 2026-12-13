import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';
import 'offline_read_helper.dart';

/// Result of running outbox push batches.
class SyncPushOutcome {
  const SyncPushOutcome({
    required this.mutated,
    required this.autoReconciledVisit,
  });

  final bool mutated;
  final bool autoReconciledVisit;
}

/// Handles outbox push batching (`POST /api/v1/sync/push`), clientId/serverId
/// chaining, backoff scheduling, and `VISIT_ALREADY_COMMITTED` reconciliation.
class SyncPushHandler {
  const SyncPushHandler._();

  static const int pageLimit = 100;

  /// Pushes all eligible `pending` outbox operations in ordered batches of up
  /// to [pageLimit].
  ///
  /// Filters `nextRetryAt` in SQL so backoff rows do not truncate a batch, and
  /// skips rows whose upstream `childClientId`/`visitClientId` is conflicted.
  static Future<SyncPushOutcome> runPush(
    AppDatabase db,
    Dio dio,
    String userId,
  ) async {
    final now = DateTime.now();
    var lastSeq = 0;
    var mutated = false;
    var autoReconciledVisit = false;

    while (true) {
      final blockedClientIds = await _loadBlockedClientIds(db, userId);
      final eligible = <SyncOutboxData>[];
      var exhausted = false;

      while (eligible.length < pageLimit) {
        final rows =
            await (db.select(db.syncOutbox)
                  ..where(
                    (t) =>
                        t.userId.equals(userId) &
                        t.status.equals('pending') &
                        t.seq.isBiggerThanValue(lastSeq) &
                        (t.nextRetryAt.isNull() |
                            t.nextRetryAt.isSmallerOrEqualValue(now)),
                  )
                  ..orderBy([(t) => OrderingTerm.asc(t.seq)])
                  ..limit(pageLimit))
                .get();

        if (rows.isEmpty) {
          exhausted = true;
          break;
        }

        for (final row in rows) {
          lastSeq = row.seq;
          if (!_isBlockedByUpstream(row, blockedClientIds)) {
            eligible.add(row);
            if (eligible.length == pageLimit) break;
          }
        }

        if (rows.length < pageLimit && eligible.length < pageLimit) {
          exhausted = true;
          break;
        }
      }

      if (eligible.isEmpty) {
        break;
      }

      final operations = eligible.map((row) {
        final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
        return <String, dynamic>{
          'operationId': row.operationId,
          'type': row.type,
          if (row.targetClientId != null) 'clientId': row.targetClientId,
          if (row.targetServerId != null) 'targetId': row.targetServerId,
          if (row.baseVersion != null) 'baseVersion': row.baseVersion,
          'payload': payload,
        };
      }).toList();

      try {
        final response = await dio.post<Map<String, dynamic>>(
          AppConfig.syncPushEndpoint,
          data: {'operations': operations},
        );
        final results =
            (response.data?['results'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .toList();

        final reconciled = await _processPushResults(db, eligible, results);
        mutated = true;
        if (reconciled) autoReconciledVisit = true;

        if (exhausted) {
          break;
        }
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode ?? 0;
        if (isNetworkOrTimeoutError(e) || statusCode >= 500) {
          await _scheduleBackoff(db, eligible);
          rethrow;
        }
        rethrow;
      }
    }

    return SyncPushOutcome(
      mutated: mutated,
      autoReconciledVisit: autoReconciledVisit,
    );
  }

  static Future<Set<String>> _loadBlockedClientIds(
    AppDatabase db,
    String userId,
  ) async {
    final conflictedRows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  t.userId.equals(userId) &
                  (t.status.equals('conflict') | t.status.equals('rejected')),
            ))
            .get();

    final blocked = <String>{};
    for (final row in conflictedRows) {
      if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
        blocked.add(row.targetClientId!);
      }
    }
    return blocked;
  }

  static bool _isBlockedByUpstream(
    SyncOutboxData row,
    Set<String> blockedClientIds,
  ) {
    if (blockedClientIds.isEmpty) return false;
    if (row.targetClientId != null &&
        blockedClientIds.contains(row.targetClientId)) {
      return true;
    }
    final payload = jsonDecode(row.payloadJson) as Map<String, dynamic>;
    final childClientId = payload['childClientId'] as String?;
    if (childClientId != null && blockedClientIds.contains(childClientId)) {
      return true;
    }
    final visitClientId = payload['visitClientId'] as String?;
    if (visitClientId != null && blockedClientIds.contains(visitClientId)) {
      return true;
    }
    return false;
  }

  static Future<bool> _processPushResults(
    AppDatabase db,
    List<SyncOutboxData> batch,
    List<Map<String, dynamic>> results,
  ) async {
    final byOpId = {for (final r in batch) r.operationId: r};
    var autoReconciledVisit = false;
    await db.transaction(() async {
      for (final res in results) {
        final opId = res['operationId'] as String?;
        if (opId == null) continue;
        final row = byOpId[opId];
        if (row == null) continue;

        final status = res['status'] as String? ?? '';
        if (status == 'applied' || status == 'duplicate') {
          await _applyOutboxSuccess(db, row, res);
          await (db.delete(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(opId))).go();
        } else if (status == 'dependency_failed') {
          final error = res['error'] as Map<String, dynamic>?;
          await (db.update(
            db.syncOutbox,
          )..where((t) => t.operationId.equals(opId))).write(
            SyncOutboxCompanion(
              status: const Value('dependency_failed'),
              errorCode: Value(error?['code'] as String?),
              errorMessage: Value(error?['message'] as String?),
            ),
          );
        } else if (status == 'conflict' || status == 'rejected') {
          final error = res['error'] as Map<String, dynamic>?;
          final errorCode = error?['code'] as String?;
          if (row.type == 'update_visit' &&
              errorCode == 'VISIT_ALREADY_COMMITTED') {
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

    if (row.type == 'create_child' || row.type == 'update_child') {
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
        if (serverRecord != null) {
          rawMap.addAll(serverRecord);
        }
        if (serverId != null) rawMap['id'] = serverId;
        if (medicalRecordId != null) {
          rawMap['medicalRecordId'] = medicalRecordId;
        }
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

        await (db.update(db.cachedVisits)
              ..where((t) => t.childClientId.equals(clientId)))
            .write(CachedVisitsCompanion(childServerId: Value(serverId)));

        final queuedOps = await db.select(db.syncOutbox).get();
        for (final op in queuedOps) {
          if (op.operationId == row.operationId) continue;
          final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
          if (payload['childClientId'] == clientId) {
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
    } else if (row.type == 'create_visit' ||
        row.type == 'update_visit' ||
        row.type == 'commit_visit') {
      final clientId = row.targetClientId;
      final immIdMap =
          (res['immunizationIdMap'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, v.toString()),
          ) ??
          const <String, String>{};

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
        if (serverRecord != null) {
          rawMap.addAll(serverRecord);
        }
        if (serverId != null) rawMap['id'] = serverId;
        if (version != null) rawMap['version'] = version;
        if (row.type == 'commit_visit') {
          rawMap['status'] = 'COMMITTED';
        }

        if (immIdMap.isNotEmpty) {
          final imms = rawMap['immunizations'];
          if (imms is List) {
            rawMap['immunizations'] = imms.map((e) {
              if (e is Map<String, dynamic>) {
                final oldId = e['id'] as String?;
                if (oldId != null && immIdMap.containsKey(oldId)) {
                  return {...e, 'id': immIdMap[oldId]};
                }
              }
              return e;
            }).toList();
          }
          final kipis = rawMap['kipiReports'];
          if (kipis is List) {
            rawMap['kipiReports'] = kipis.map((e) {
              if (e is Map<String, dynamic>) {
                final oldImmId = e['immunizationRecordId'] as String?;
                if (oldImmId != null && immIdMap.containsKey(oldImmId)) {
                  return {...e, 'immunizationRecordId': immIdMap[oldImmId]};
                }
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
          final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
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
    }
  }

  static Future<void> _scheduleBackoff(
    AppDatabase db,
    List<SyncOutboxData> batch,
  ) async {
    final now = DateTime.now();
    await db.transaction(() async {
      for (final row in batch) {
        final nextRetryCount = row.retryCount + 1;
        final delaySeconds = min(300, pow(2, nextRetryCount).toInt());
        await (db.update(
          db.syncOutbox,
        )..where((t) => t.operationId.equals(row.operationId))).write(
          SyncOutboxCompanion(
            retryCount: Value(nextRetryCount),
            nextRetryAt: Value(now.add(Duration(seconds: delaySeconds))),
          ),
        );
      }
    });
  }
}
