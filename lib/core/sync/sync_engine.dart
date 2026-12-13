import 'dart:async';
import 'dart:convert';
import 'dart:math';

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
import 'conflict_resolver.dart';
import 'sync_state.dart';

/// Coordinates outbox push (`POST /api/v1/sync/push`) and delta pull (`GET /api/v1/sync/pull`).
class SyncEngine extends Notifier<SyncEngineState> {
  static const int _pageLimit = 100;
  static const Duration _resumeDebounce = Duration(seconds: 5);
  Future<void>? _inFlightSync;
  DateTime? _lastResumeTrigger;

  @override
  SyncEngineState build() {
    ref.listen<bool>(syncPausedProvider, (prev, paused) {
      if (paused) {
        state = state.copyWith(
          status: SyncStatus.pausedAuthRequired,
          clearError: true,
        );
      }
    });
    ref.listen<ConnectivityState>(connectivityProvider, (prev, next) {
      final wasOnline = prev?.isEffectivelyOnline ?? false;
      if (!wasOnline && next.isEffectivelyOnline) {
        unawaited(syncNow());
      } else if (!next.isEffectivelyOnline &&
          state.status != SyncStatus.pausedAuthRequired) {
        state = state.copyWith(status: SyncStatus.offline, clearError: true);
      }
    });
    return const SyncEngineState();
  }

  /// Triggers an initial bootstrap pull (e.g. after login) when online.
  Future<void> triggerBootstrap() async {
    await syncNow();
  }

  /// Debounced trigger for app foreground resume.
  Future<void> onAppResumed() async {
    final now = DateTime.now();
    if (_lastResumeTrigger != null &&
        now.difference(_lastResumeTrigger!) < _resumeDebounce) {
      return;
    }
    _lastResumeTrigger = now;
    if (ref.read(connectivityProvider).isEffectivelyOnline) {
      await syncNow();
    }
  }

  /// Refreshes pending and conflict counts from `sync_outbox`.
  Future<void> refreshCounts() async {
    final db = ref.read(appDatabaseProvider);
    final rows = await db.select(db.syncOutbox).get();
    final pending = rows
        .where((r) => r.status == 'pending' || r.status == 'in_flight')
        .length;
    final conflicts = rows
        .where((r) => r.status == 'conflict' || r.status == 'rejected')
        .length;
    if (!ref.mounted) return;
    state = state.copyWith(pendingCount: pending, conflictCount: conflicts);
  }

  /// Triggers a manual or automatic push-then-pull sync.
  Future<void> syncNow() async {
    if (_inFlightSync != null) {
      await _inFlightSync;
      return;
    }
    final future = _runSync();
    _inFlightSync = future;
    try {
      await future;
    } finally {
      _inFlightSync = null;
    }
  }

  Future<void> _runSync() async {
    if (ref.read(syncPausedProvider)) {
      await refreshCounts();
      if (!ref.mounted) return;
      state = state.copyWith(
        status: SyncStatus.pausedAuthRequired,
        clearError: true,
      );
      return;
    }

    final connectivity = ref.read(connectivityProvider);
    if (!connectivity.isEffectivelyOnline) {
      await refreshCounts();
      if (!ref.mounted) return;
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
      await _runPush(db, dio, userId);
      await _runPull(db, dio, userId);
      await refreshCounts();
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
      await refreshCounts();
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        status: SyncStatus.error,
        errorMessage: 'Sync failed. Please try again.',
      );
      await refreshCounts();
    }
  }

  Future<void> _runPush(AppDatabase db, Dio dio, String userId) async {
    final now = DateTime.now();
    while (true) {
      final allPending =
          await (db.select(db.syncOutbox)
                ..where(
                  (t) => t.userId.equals(userId) & t.status.equals('pending'),
                )
                ..orderBy([(t) => OrderingTerm.asc(t.seq)])
                ..limit(_pageLimit))
              .get();

      final eligible = allPending
          .where((r) => r.nextRetryAt == null || !r.nextRetryAt!.isAfter(now))
          .toList();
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

        await _processPushResults(db, eligible, results);
        ref.read(clinicalEpochProvider.notifier).notifyMutation();

        if (eligible.length < _pageLimit) {
          break;
        }
      } on DioException catch (e) {
        final statusCode = e.response?.statusCode ?? 0;
        if (_isNetworkError(e) || statusCode >= 500) {
          await _scheduleBackoff(db, eligible);
          rethrow;
        }
        rethrow;
      }
    }
  }

  int _noticeSeq = 0;

  Future<void> _processPushResults(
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

    if (autoReconciledVisit) {
      state = state.copyWith(
        lastNotice: SyncNotice(
          id: ++_noticeSeq,
          message: 'Visit was already committed on the server. Local draft changes were discarded because committed visits are immutable.',
        ),
      );
    }
  }

  Future<void> _reconcileAlreadyCommittedVisit(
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

  /// Resets `dependency_failed` or backoff-delayed outbox items to `pending`
  /// and triggers an immediate sync.
  Future<void> retryOutbox() async {
    final db = ref.read(appDatabaseProvider);
    await (db.update(db.syncOutbox)..where(
          (t) =>
              t.status.equals('dependency_failed') | t.status.equals('pending'),
        ))
        .write(
          const SyncOutboxCompanion(
            status: Value('pending'),
            nextRetryAt: Value(null),
          ),
        );
    await refreshCounts();
    await syncNow();
  }

  /// Resolves a `VERSION_CONFLICT` by submitting merged [updatedPayload] with
  /// [serverVersion] as the new `baseVersion` and a rotated `operationId`.
  Future<void> resolveVersionConflictKeepMerged({
    required String operationId,
    required Map<String, dynamic> updatedPayload,
    required int serverVersion,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveVersionConflictKeepMerged(
      db,
      operationId: operationId,
      updatedPayload: updatedPayload,
      serverVersion: serverVersion,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `VERSION_CONFLICT` by adopting `serverRecord` locally and
  /// discarding the conflicted outbox operation.
  Future<void> resolveVersionConflictDiscardLocal({
    required String operationId,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveVersionConflictDiscardLocal(
      db,
      operationId: operationId,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_CHILD_NIK` by linking to the existing server Child
  /// and atomically rewiring queued downstream operations.
  Future<void> resolveDuplicateChildNikLinkExisting({
    required String operationId,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateChildNikLinkExisting(
      db,
      operationId: operationId,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_CHILD_NIK` by updating the child NIK and
  /// resubmitting with a new `operationId`.
  Future<void> resolveDuplicateChildNikEditNik({
    required String operationId,
    required String newNik,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateChildNikEditNik(
      db,
      operationId: operationId,
      newNik: newNik,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_GUARDIAN_NIK` by linking `serverRecord.id` as
  /// `guardianProfileId` and resubmitting with a new `operationId`.
  Future<void> resolveDuplicateGuardianNikLinkExisting({
    required String operationId,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateGuardianNikLinkExisting(
      db,
      operationId: operationId,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_GUARDIAN_NIK` by updating the guardian NIK and
  /// resubmitting with a new `operationId`.
  Future<void> resolveDuplicateGuardianNikEditNik({
    required String operationId,
    required String newNik,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateGuardianNikEditNik(
      db,
      operationId: operationId,
      newNik: newNik,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_IMMUNIZATION_DOSE` by removing the duplicate doses
  /// at [indicesToRemove] and resubmitting with a new `operationId`.
  Future<void> resolveDuplicateDoseRemove({
    required String operationId,
    required List<int> indicesToRemove,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateDoseRemove(
      db,
      operationId: operationId,
      indicesToRemove: indicesToRemove,
    );
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_IMMUNIZATION_DOSE` by marking the conflicting doses
  /// with `overrideDuplicate: true` and resubmitting with a new `operationId`.
  Future<void> resolveDuplicateDoseOverride({
    required String operationId,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateDoseOverride(
      db,
      operationId: operationId,
    );
    await _afterConflictResolved();
  }

  Future<void> _afterConflictResolved() async {
    if (!ref.mounted) return;
    ref.read(clinicalEpochProvider.notifier).notifyMutation();
    await refreshCounts();
    await syncNow();
  }

  Future<void> _applyOutboxSuccess(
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

        // Rewrite any queued visits referencing this childClientId.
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

      // Rewrite remaining queued outbox operations referencing old clientIds.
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

  Future<void> _scheduleBackoff(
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

  Future<void> _runPull(AppDatabase db, Dio dio, String userId) async {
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
          final clientId = raw['clientId'] as String?;
          final existing =
              await (db.select(db.cachedChildren)..where(
                    (t) =>
                        t.serverId.equals(id) |
                        t.localId.equals(id) |
                        (clientId != null
                            ? t.clientId.equals(clientId)
                            : const Constant(false)),
                  ))
                  .getSingleOrNull();
          await db
              .into(db.cachedChildren)
              .insertOnConflictUpdate(
                CachedChildrenCompanion.insert(
                  localId: existing?.localId ?? id,
                  serverId: Value(id),
                  clientId: Value(clientId ?? existing?.clientId),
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
          final clientId = raw['clientId'] as String?;
          final existing =
              await (db.select(db.cachedVisits)..where(
                    (t) =>
                        t.serverId.equals(id) |
                        t.localId.equals(id) |
                        (clientId != null
                            ? t.clientId.equals(clientId)
                            : const Constant(false)),
                  ))
                  .getSingleOrNull();
          await db
              .into(db.cachedVisits)
              .insertOnConflictUpdate(
                CachedVisitsCompanion.insert(
                  localId: existing?.localId ?? id,
                  serverId: Value(id),
                  clientId: Value(clientId ?? existing?.clientId),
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
