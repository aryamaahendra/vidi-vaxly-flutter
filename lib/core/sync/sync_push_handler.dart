import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';
import 'offline_read_helper.dart';
import 'sync_constants.dart';
import 'sync_push_result_processor.dart';

/// Result of running outbox push batches.
class SyncPushOutcome {
  const SyncPushOutcome({
    required this.mutated,
    required this.autoReconciledVisit,
  });

  final bool mutated;
  final bool autoReconciledVisit;
}

/// Handles outbox push batching (`POST /api/v1/sync/push`), `in_flight` state
/// transitions, and retry backoff scheduling.
class SyncPushHandler {
  const SyncPushHandler._();

  static const int pageLimit = 100;

  /// Pushes all eligible `pending` outbox operations in ordered batches of up
  /// to [pageLimit].
  ///
  /// Recovers any stale `in_flight` rows from an interrupted push first,
  /// marks each batch as `in_flight` before sending, and reverts rows to
  /// `pending` (with backoff on network/5xx errors) if the request fails.
  static Future<SyncPushOutcome> runPush(
    AppDatabase db,
    Dio dio,
    String userId, {
    void Function()? onBatchInFlight,
  }) async {
    final now = DateTime.now();
    var lastSeq = 0;
    var mutated = false;
    var autoReconciledVisit = false;

    // Recover any stale in_flight rows left over by an interrupted process.
    await (db.update(db.syncOutbox)..where(
          (t) =>
              t.userId.equals(userId) & t.status.equals(OutboxStatus.inFlight),
        ))
        .write(const SyncOutboxCompanion(status: Value(OutboxStatus.pending)));

    final blockedIds = <String>{};

    while (true) {
      blockedIds.addAll(await _loadBlockedIds(db, userId, now));
      final eligible = <SyncOutboxData>[];
      var exhausted = false;

      while (eligible.length < pageLimit) {
        final rows =
            await (db.select(db.syncOutbox)
                  ..where(
                    (t) =>
                        t.userId.equals(userId) &
                        t.status.equals(OutboxStatus.pending) &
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
          if (_isBlockedByUpstream(row, blockedIds)) {
            if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
              blockedIds.add(row.targetClientId!);
            }
            if (row.targetServerId != null && row.targetServerId!.isNotEmpty) {
              blockedIds.add(row.targetServerId!);
            }
            continue;
          }
          eligible.add(row);
          if (eligible.length == pageLimit) break;
        }

        if (rows.length < pageLimit && eligible.length < pageLimit) {
          exhausted = true;
          break;
        }
      }

      if (eligible.isEmpty) {
        break;
      }

      final validBatch = <SyncOutboxData>[];
      final operations = <Map<String, dynamic>>[];
      for (final row in eligible) {
        final payload = _tryDecodePayload(row.payloadJson);
        if (payload == null) {
          await _markRowRejected(
            db,
            row.operationId,
            errorCode: 'INVALID_PAYLOAD',
            errorMessage: 'Corrupt local operation payload',
          );
          mutated = true;
          continue;
        }
        validBatch.add(row);
        operations.add(<String, dynamic>{
          'operationId': row.operationId,
          'type': row.type,
          if (row.targetClientId != null) 'clientId': row.targetClientId,
          if (row.targetServerId != null) 'targetId': row.targetServerId,
          if (row.baseVersion != null) 'baseVersion': row.baseVersion,
          'payload': payload,
        });
      }

      if (validBatch.isEmpty) {
        if (exhausted) break;
        continue;
      }

      await _markBatchStatus(db, validBatch, OutboxStatus.inFlight);
      onBatchInFlight?.call();

      try {
        final response = await dio.post<Map<String, dynamic>>(
          AppConfig.syncPushEndpoint,
          data: {'operations': operations},
        );
        final results =
            (response.data?['results'] as List<dynamic>? ?? const [])
                .whereType<Map<String, dynamic>>()
                .toList();

        final reconciled = await SyncPushResultProcessor.processResults(
          db,
          validBatch,
          results,
        );
        mutated = true;
        if (reconciled) autoReconciledVisit = true;

        if (exhausted) {
          break;
        }
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode ?? 0;
        if (isNetworkOrTimeoutError(e) ||
            statusCode >= 500 ||
            statusCode == 408 ||
            statusCode == 429) {
          await _scheduleBackoff(db, validBatch);
        } else if (statusCode >= 400 && statusCode < 500 && statusCode != 401) {
          final message = _extractDioErrorMessage(e, statusCode);
          await _markBatchRejected(db, validBatch, message);
        } else {
          await _markBatchStatus(db, validBatch, OutboxStatus.pending);
        }
        rethrow;
      } catch (_) {
        await _markBatchStatus(db, validBatch, OutboxStatus.pending);
        rethrow;
      }
    }

    return SyncPushOutcome(
      mutated: mutated,
      autoReconciledVisit: autoReconciledVisit,
    );
  }

  static Future<void> _markBatchStatus(
    AppDatabase db,
    List<SyncOutboxData> batch,
    String status,
  ) async {
    final opIds = batch.map((r) => r.operationId).toList();
    await (db.update(db.syncOutbox)..where((t) => t.operationId.isIn(opIds)))
        .write(SyncOutboxCompanion(status: Value(status)));
  }

  static Future<void> _markRowRejected(
    AppDatabase db,
    String operationId, {
    String? errorCode,
    required String errorMessage,
  }) async {
    await (db.update(
      db.syncOutbox,
    )..where((t) => t.operationId.equals(operationId))).write(
      SyncOutboxCompanion(
        status: const Value(OutboxStatus.rejected),
        errorCode: Value(errorCode),
        errorMessage: Value(errorMessage),
      ),
    );
  }

  static Future<void> _markBatchRejected(
    AppDatabase db,
    List<SyncOutboxData> batch,
    String errorMessage,
  ) async {
    final opIds = batch.map((r) => r.operationId).toList();
    await (db.update(
      db.syncOutbox,
    )..where((t) => t.operationId.isIn(opIds))).write(
      SyncOutboxCompanion(
        status: const Value(OutboxStatus.rejected),
        errorMessage: Value(errorMessage),
      ),
    );
  }

  static String _extractDioErrorMessage(DioException e, int statusCode) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      final nestedError = data['error'];
      if (nestedError is Map<String, dynamic>) {
        final msg = nestedError['message'] as String?;
        if (msg != null && msg.isNotEmpty) return msg;
      }
      final msg = data['message'] as String?;
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return 'Server rejected operation (HTTP $statusCode)';
  }

  static Map<String, dynamic>? _tryDecodePayload(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  static Future<Set<String>> _loadBlockedIds(
    AppDatabase db,
    String userId,
    DateTime now,
  ) async {
    final blockingRows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  t.userId.equals(userId) &
                  (t.status.isIn(const [
                        OutboxStatus.conflict,
                        OutboxStatus.rejected,
                        OutboxStatus.dependencyFailed,
                      ]) |
                      (t.status.equals(OutboxStatus.pending) &
                          t.nextRetryAt.isNotNull() &
                          t.nextRetryAt.isBiggerThanValue(now))),
            ))
            .get();

    final blocked = <String>{};
    for (final row in blockingRows) {
      if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
        blocked.add(row.targetClientId!);
      }
      if (row.targetServerId != null && row.targetServerId!.isNotEmpty) {
        blocked.add(row.targetServerId!);
      }
      final payload = _tryDecodePayload(row.payloadJson);
      if (payload != null) {
        final childClientId = payload['childClientId'];
        if (childClientId is String && childClientId.isNotEmpty) {
          blocked.add(childClientId);
        }
        final visitClientId = payload['visitClientId'];
        if (visitClientId is String && visitClientId.isNotEmpty) {
          blocked.add(visitClientId);
        }
      }
    }
    return blocked;
  }

  static bool _isBlockedByUpstream(SyncOutboxData row, Set<String> blockedIds) {
    if (blockedIds.isEmpty) return false;
    if (row.targetClientId != null && blockedIds.contains(row.targetClientId)) {
      return true;
    }
    if (row.targetServerId != null && blockedIds.contains(row.targetServerId)) {
      return true;
    }
    final payload = _tryDecodePayload(row.payloadJson);
    if (payload == null) return false;
    for (final key in const [
      'childClientId',
      'visitClientId',
      'childId',
      'visitId',
    ]) {
      final ref = payload[key];
      if (ref is String && blockedIds.contains(ref)) {
        return true;
      }
    }
    return false;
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
            status: const Value(OutboxStatus.pending),
            retryCount: Value(nextRetryCount),
            nextRetryAt: Value(now.add(Duration(seconds: delaySeconds))),
          ),
        );
      }
    });
  }
}
