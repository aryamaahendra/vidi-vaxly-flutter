/// High-level state of the offline sync engine.
enum SyncStatus { idle, syncing, offline, pausedAuthRequired, error }

/// Immutable state exposed by [SyncEngine].
class SyncEngineState {
  const SyncEngineState({
    this.status = SyncStatus.idle,
    this.pendingCount = 0,
    this.conflictCount = 0,
    this.lastSyncedAt,
    this.errorMessage,
  });

  final SyncStatus status;
  final int pendingCount;
  final int conflictCount;
  final DateTime? lastSyncedAt;
  final String? errorMessage;

  SyncEngineState copyWith({
    SyncStatus? status,
    int? pendingCount,
    int? conflictCount,
    DateTime? lastSyncedAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SyncEngineState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      conflictCount: conflictCount ?? this.conflictCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
