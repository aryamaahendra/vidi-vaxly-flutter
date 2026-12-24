/// High-level state of the offline sync engine.
enum SyncStatus { idle, syncing, offline, pausedAuthRequired, error }

/// Non-blocking notice emitted by [SyncEngine] (e.g. auto-reconciled visit).
class SyncNotice {
  const SyncNotice({required this.id, required this.message});

  final int id;
  final String message;
}

/// Immutable state exposed by [SyncEngine].
class SyncEngineState {
  const SyncEngineState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.conflictCount = 0,
    this.lastSyncedAt,
    this.errorMessage,
    this.lastNotice,
  });

  final SyncStatus status;
  final int pendingCount;
  final int conflictCount;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final SyncNotice? lastNotice;

  SyncEngineState copyWith({
    SyncStatus? status,
    int? pendingCount,
    int? conflictCount,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    String? errorMessage,
    bool clearError = false,
    SyncNotice? lastNotice,
  }) {
    return SyncEngineState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      conflictCount: conflictCount ?? this.conflictCount,
      lastSyncedAt: clearLastSyncedAt
          ? null
          : (lastSyncedAt ?? this.lastSyncedAt),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastNotice: lastNotice ?? this.lastNotice,
    );
  }
}
