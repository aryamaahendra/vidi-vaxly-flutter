import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';

import '../config/app_config.dart';
import '../database/app_database.dart';
import '../utils/date_utils.dart';
import 'offline_read_helper.dart';
import 'sync_constants.dart';
import 'sync_push_result_processor.dart';

/// Result of running outbox push batches.
class SyncPushOutcome {
  const SyncPushOutcome({
    required this.mutated,
    required this.autoReconciledVisit,
    this.cancelled = false,
  });

  final bool mutated;
  final bool autoReconciledVisit;
  final bool cancelled;
}

/// Handles outbox push batching (`POST /api/v1/sync/push`), `in_flight` state
/// transitions, same-target FIFO barriers, 400/422 bisection, and backoff.
class SyncPushHandler {
  const SyncPushHandler._();

  static const int pageLimit = 100;

  /// Pushes all eligible `pending` outbox operations in ordered batches of up
  /// to [pageLimit], keeping at most one mutation per target entity per batch.
  static Future<SyncPushOutcome> runPush(
    AppDatabase db,
    Dio dio,
    String userId, {
    void Function()? onBatchInFlight,
    CancelToken? cancelToken,
    bool Function()? isStillActive,
  }) async {
    bool isActive() =>
        !(cancelToken?.isCancelled ?? false) &&
        (isStillActive == null || isStillActive());

    if (!isActive()) {
      return const SyncPushOutcome(
        mutated: false,
        autoReconciledVisit: false,
        cancelled: true,
      );
    }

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
      if (!isActive()) {
        return SyncPushOutcome(
          mutated: mutated,
          autoReconciledVisit: autoReconciledVisit,
          cancelled: true,
        );
      }

      blockedIds.addAll(await _loadBlockedIds(db, userId, now));
      final eligible = <SyncOutboxData>[];
      final batchTargetIds = <String>{};
      var exhausted = false;
      var stoppedOnTargetCollision = false;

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
          final targetIds = _extractTargetIds(row);
          if (_isBlockedByUpstream(row, blockedIds)) {
            lastSeq = row.seq;
            blockedIds.addAll(targetIds);
            continue;
          }
          // Stop filling on the first same-target collision without advancing
          // lastSeq so version propagation / ID rewiring runs before the next op.
          if (targetIds.any(batchTargetIds.contains)) {
            stoppedOnTargetCollision = true;
            break;
          }
          lastSeq = row.seq;
          eligible.add(row);
          batchTargetIds.addAll(targetIds);
          if (eligible.length == pageLimit) break;
        }

        if (stoppedOnTargetCollision) break;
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
        if (!isActive()) {
          return SyncPushOutcome(
            mutated: mutated,
            autoReconciledVisit: autoReconciledVisit,
            cancelled: true,
          );
        }
        final payload = _tryDecodePayload(row.payloadJson);
        if (payload == null) {
          await _markRowRejected(
            db,
            row.operationId,
            errorCode: PermanentRejectErrorCode.invalidPayload,
            errorMessage: 'Corrupt local operation payload',
          );
          mutated = true;
          continue;
        }
        validBatch.add(row);
        operations.add(_serializeOperation(row, payload));
      }

      if (validBatch.isEmpty) {
        if (exhausted) break;
        continue;
      }

      if (!isActive()) {
        return SyncPushOutcome(
          mutated: mutated,
          autoReconciledVisit: autoReconciledVisit,
          cancelled: true,
        );
      }

      await _markBatchStatus(db, validBatch, OutboxStatus.inFlight);
      onBatchInFlight?.call();

      final outcome = await _sendBatchWithBisection(
        db,
        dio,
        validBatch,
        operations,
        cancelToken: cancelToken,
        isActive: isActive,
      );
      mutated = mutated || outcome.mutated;
      autoReconciledVisit = autoReconciledVisit || outcome.autoReconciledVisit;
      if (outcome.cancelled) {
        return SyncPushOutcome(
          mutated: mutated,
          autoReconciledVisit: autoReconciledVisit,
          cancelled: true,
        );
      }

      if (exhausted && !stoppedOnTargetCollision) {
        break;
      }
    }

    return SyncPushOutcome(
      mutated: mutated,
      autoReconciledVisit: autoReconciledVisit,
    );
  }

  static Future<SyncPushOutcome> _sendBatchWithBisection(
    AppDatabase db,
    Dio dio,
    List<SyncOutboxData> batch,
    List<Map<String, dynamic>> operations, {
    CancelToken? cancelToken,
    required bool Function() isActive,
  }) async {
    if (!isActive()) {
      return const SyncPushOutcome(
        mutated: false,
        autoReconciledVisit: false,
        cancelled: true,
      );
    }

    try {
      final response = await dio.post<Map<String, dynamic>>(
        AppConfig.syncPushEndpoint,
        data: {'operations': operations},
        cancelToken: cancelToken,
      );
      if (!isActive()) {
        return const SyncPushOutcome(
          mutated: false,
          autoReconciledVisit: false,
          cancelled: true,
        );
      }
      final results = (response.data?['results'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final reconciled = await SyncPushResultProcessor.processResults(
        db,
        batch,
        results,
      );
      return SyncPushOutcome(mutated: true, autoReconciledVisit: reconciled);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.cancel || !isActive()) {
        return const SyncPushOutcome(
          mutated: false,
          autoReconciledVisit: false,
          cancelled: true,
        );
      }
      final statusCode = e.response?.statusCode ?? 0;
      if (isNetworkOrTimeoutError(e) ||
          statusCode >= 500 ||
          statusCode == 408 ||
          statusCode == 429 ||
          statusCode == 403) {
        await _scheduleBackoff(db, batch);
        rethrow;
      } else if (statusCode == 400 || statusCode == 422) {
        if (batch.length > 1) {
          final mid = batch.length ~/ 2;
          final left = await _sendBatchWithBisection(
            db,
            dio,
            batch.sublist(0, mid),
            operations.sublist(0, mid),
            cancelToken: cancelToken,
            isActive: isActive,
          );
          if (left.cancelled) {
            return left;
          }
          final right = await _sendBatchWithBisection(
            db,
            dio,
            batch.sublist(mid),
            operations.sublist(mid),
            cancelToken: cancelToken,
            isActive: isActive,
          );
          return SyncPushOutcome(
            mutated: left.mutated || right.mutated,
            autoReconciledVisit:
                left.autoReconciledVisit || right.autoReconciledVisit,
            cancelled: right.cancelled,
          );
        }
        final message = _extractDioErrorMessage(e, statusCode);
        await _markRowRejected(
          db,
          batch.single.operationId,
          errorMessage: message,
        );
        return const SyncPushOutcome(mutated: true, autoReconciledVisit: false);
      } else if (statusCode >= 400 && statusCode < 500 && statusCode != 401) {
        final message = _extractDioErrorMessage(e, statusCode);
        await _markBatchRejected(db, batch, message);
        rethrow;
      } else {
        if (isActive()) {
          await _markBatchStatus(db, batch, OutboxStatus.pending);
        }
        rethrow;
      }
    } catch (_) {
      if (isActive()) {
        await _markBatchStatus(db, batch, OutboxStatus.pending);
      }
      rethrow;
    }
  }

  static Set<String> _extractTargetIds(SyncOutboxData row) {
    final ids = <String>{};
    if (row.targetClientId != null && row.targetClientId!.isNotEmpty) {
      ids.add(row.targetClientId!);
    }
    if (row.targetServerId != null && row.targetServerId!.isNotEmpty) {
      ids.add(row.targetServerId!);
    }
    return ids;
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

  static Map<String, dynamic> _serializeOperation(
    SyncOutboxData row,
    Map<String, dynamic> payload,
  ) {
    final operation = {
      ...payload,
      'operationId': row.operationId,
      'type': row.type,
    };
    final serverId = row.targetServerId;
    final clientId = row.targetClientId;
    switch (row.type) {
      case OutboxOpType.createChild:
      case OutboxOpType.createVisit:
        operation['clientId'] = clientId;
        if (row.type == OutboxOpType.createVisit) {
          final date = operation['visitDate'];
          if (date is String) {
            final parsed = DateTime.tryParse(date);
            if (parsed != null && !parsed.isUtc) {
              operation['visitDate'] = toUtcMidnightIsoString(parsed);
            }
          }
        }
      case OutboxOpType.updateChild:
      case OutboxOpType.updateVisit:
      case OutboxOpType.commitVisit:
        final child = row.type == OutboxOpType.updateChild;
        final serverKey = child ? 'childId' : 'visitId';
        final clientKey = child ? 'childClientId' : 'visitClientId';
        operation['baseVersion'] = row.baseVersion;
        // A local target can acquire a server ID while waiting in the outbox.
        operation.remove(serverId == null ? serverKey : clientKey);
        operation[serverId == null ? clientKey : serverKey] =
            serverId ?? clientId;
    }
    return operation;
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
