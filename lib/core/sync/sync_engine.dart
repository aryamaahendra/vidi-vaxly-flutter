import 'dart:async';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/providers/clinical_events_provider.dart';
import '../auth/session_provider.dart';
import '../connectivity/connectivity_provider.dart';
import '../database/app_database.dart';
import '../database/database_executor.dart';
import '../network/api_client.dart';
import 'conflict_resolver.dart';
import 'offline_read_helper.dart';
import 'sync_constants.dart';
import 'sync_pull_handler.dart';
import 'sync_push_handler.dart';
import 'sync_state.dart';

/// Coordinates outbox push (`POST /api/v1/sync/push`) and delta pull (`GET /api/v1/sync/pull`).
class SyncEngine extends Notifier<SyncEngineState> {
  static const Duration _resumeDebounce = Duration(seconds: 5);
  Future<void>? _inFlightSync;
  bool _inFlightBootstrap = false;
  bool _resyncRequested = false;
  DateTime? _lastResumeTrigger;
  int _noticeSeq = 0;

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
    ref.listen<bool>(databaseRecreatedProvider, (prev, recreated) {
      if (recreated &&
          ref.read(connectivityProvider).isEffectivelyOnline &&
          ref.read(sessionProvider) is SessionAuthenticated) {
        ref.read(databaseRecreatedProvider.notifier).clear();
        unawaited(triggerBootstrap());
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
    if (_inFlightSync != null) {
      while (_inFlightSync != null) {
        await _inFlightSync;
      }
      return;
    }
    _inFlightBootstrap = true;
    try {
      await syncNow();
    } finally {
      _inFlightBootstrap = false;
    }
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
        .where(
          (r) =>
              r.status == OutboxStatus.pending ||
              r.status == OutboxStatus.inFlight ||
              r.status == OutboxStatus.dependencyFailed,
        )
        .length;
    final conflicts = rows
        .where(
          (r) =>
              r.status == OutboxStatus.conflict ||
              r.status == OutboxStatus.rejected,
        )
        .length;
    if (!ref.mounted) return;
    state = state.copyWith(pendingCount: pending, conflictCount: conflicts);
  }

  /// Triggers a manual or automatic push-then-pull sync.
  Future<void> syncNow() async {
    if (_inFlightSync != null) {
      if (!_inFlightBootstrap) {
        _resyncRequested = true;
      }
      while (_inFlightSync != null) {
        await _inFlightSync;
      }
      return;
    }
    final future = _runSyncLoop();
    _inFlightSync = future;
    try {
      await future;
    } finally {
      _inFlightSync = null;
    }
  }

  Future<void> _runSyncLoop() async {
    do {
      _resyncRequested = false;
      await _runSync();
    } while (_resyncRequested && ref.mounted);
  }

  Future<void> _waitForInFlightSync() async {
    while (_inFlightSync != null) {
      await _inFlightSync;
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
      final pushOutcome = await SyncPushHandler.runPush(db, dio, userId);
      if (pushOutcome.mutated) {
        ref.read(clinicalEpochProvider.notifier).notifyMutation();
      }
      if (pushOutcome.autoReconciledVisit && ref.mounted) {
        state = state.copyWith(
          lastNotice: SyncNotice(
            id: ++_noticeSeq,
            message: 'Visit was already committed on the server. Local draft changes were discarded because committed visits are immutable.',
          ),
        );
      }

      final syncedAt = await SyncPullHandler.runPull(db, dio, userId);
      if (!ref.mounted) return;
      state = state.copyWith(
        status: SyncStatus.idle,
        lastSyncedAt: syncedAt,
        clearError: true,
      );
      ref.read(clinicalEpochProvider.notifier).notifyMutation();
      await refreshCounts();
    } on DioException catch (e) {
      if (!ref.mounted) return;
      if (e.response?.statusCode == 401) {
        state = state.copyWith(
          status: SyncStatus.pausedAuthRequired,
          clearError: true,
        );
      } else if (isNetworkOrTimeoutError(e)) {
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

  /// Resets `dependency_failed` or backoff-delayed outbox items to `pending`
  /// and triggers an immediate sync when online and authenticated.
  ///
  /// Returns `false` without mutating queue statuses when offline or paused.
  Future<bool> retryOutbox() async {
    await _waitForInFlightSync();
    if (!ref.mounted) return false;
    if (ref.read(syncPausedProvider)) {
      await refreshCounts();
      if (!ref.mounted) return false;
      state = state.copyWith(
        status: SyncStatus.pausedAuthRequired,
        clearError: true,
      );
      return false;
    }
    if (!ref.read(connectivityProvider).isEffectivelyOnline) {
      await refreshCounts();
      if (!ref.mounted) return false;
      state = state.copyWith(status: SyncStatus.offline, clearError: true);
      return false;
    }
    final db = ref.read(appDatabaseProvider);
    await (db.update(db.syncOutbox)..where(
          (t) =>
              t.status.equals(OutboxStatus.dependencyFailed) |
              t.status.equals(OutboxStatus.pending),
        ))
        .write(
          const SyncOutboxCompanion(
            status: Value(OutboxStatus.pending),
            retryCount: Value(0),
            nextRetryAt: Value(null),
          ),
        );
    await refreshCounts();
    await syncNow();
    return true;
  }

  /// Previews cascading local records that would be deleted when discarding
  /// [operationId].
  Future<DiscardImpact> previewDiscardImpact({required String operationId}) {
    final db = ref.read(appDatabaseProvider);
    return ConflictResolver.previewDiscardImpact(db, operationId: operationId);
  }

  /// Resolves a `VERSION_CONFLICT` by submitting merged [updatedPayload] with
  /// [serverVersion] as the new `baseVersion` and a rotated `operationId`.
  Future<void> resolveVersionConflictKeepMerged({
    required String operationId,
    required Map<String, dynamic> updatedPayload,
    required int serverVersion,
  }) async {
    await _waitForInFlightSync();
    if (!ref.mounted) return;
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
    await _waitForInFlightSync();
    if (!ref.mounted) return;
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveVersionConflictDiscardLocal(
      db,
      operationId: operationId,
    );
    await _afterConflictResolved();
  }

  /// Discards any conflicted, rejected, or stuck outbox operation.
  Future<void> discardOutboxOperation({required String operationId}) async {
    await _waitForInFlightSync();
    if (!ref.mounted) return;
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.discardOutboxOperation(db, operationId: operationId);
    await _afterConflictResolved();
  }

  /// Resolves a `DUPLICATE_CHILD_NIK` by linking to the existing server Child
  /// and atomically rewiring queued downstream operations.
  Future<void> resolveDuplicateChildNikLinkExisting({
    required String operationId,
  }) async {
    await _waitForInFlightSync();
    if (!ref.mounted) return;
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
    await _waitForInFlightSync();
    if (!ref.mounted) return;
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
    await _waitForInFlightSync();
    if (!ref.mounted) return;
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
    await _waitForInFlightSync();
    if (!ref.mounted) return;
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
    await _waitForInFlightSync();
    if (!ref.mounted) return;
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
    List<int>? indicesToOverride,
  }) async {
    await _waitForInFlightSync();
    if (!ref.mounted) return;
    final db = ref.read(appDatabaseProvider);
    await ConflictResolver.resolveDuplicateDoseOverride(
      db,
      operationId: operationId,
      indicesToOverride: indicesToOverride,
    );
    await _afterConflictResolved();
  }

  Future<void> _afterConflictResolved() async {
    if (!ref.mounted) return;
    ref.read(clinicalEpochProvider.notifier).notifyMutation();
    await refreshCounts();
    await syncNow();
  }
}

/// Global provider for [SyncEngine].
final syncEngineProvider = NotifierProvider<SyncEngine, SyncEngineState>(
  SyncEngine.new,
);
