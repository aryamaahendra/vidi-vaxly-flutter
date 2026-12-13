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

      await _markBatchStatus(db, eligible, OutboxStatus.inFlight);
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
          eligible,
          results,
        );
        mutated = true;
        if (reconciled) autoReconciledVisit = true;

        if (exhausted) {
          break;
        }
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode ?? 0;
        if (isNetworkOrTimeoutError(e) || statusCode >= 500) {
          await _scheduleBackoff(db, eligible);
        } else {
          await _markBatchStatus(db, eligible, OutboxStatus.pending);
        }
        rethrow;
      } catch (_) {
        await _markBatchStatus(db, eligible, OutboxStatus.pending);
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

  static Future<Set<String>> _loadBlockedClientIds(
    AppDatabase db,
    String userId,
  ) async {
    final conflictedRows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  t.userId.equals(userId) &
                  (t.status.equals(OutboxStatus.conflict) |
                      t.status.equals(OutboxStatus.rejected)),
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
