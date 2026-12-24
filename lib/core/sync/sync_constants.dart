/// Wire and local-database status values for rows in `sync_outbox`.
abstract final class OutboxStatus {
  static const String pending = 'pending';
  static const String inFlight = 'in_flight';
  static const String dependencyFailed = 'dependency_failed';
  static const String conflict = 'conflict';
  static const String rejected = 'rejected';

  /// All non-terminal outbox statuses that block online overwrite/reads.
  static const List<String> activeStatuses = [
    pending,
    inFlight,
    dependencyFailed,
    conflict,
    rejected,
  ];
}

/// Supported operation types persisted in `sync_outbox` and sent to `/sync/push`.
abstract final class OutboxOpType {
  static const String createChild = 'create_child';
  static const String updateChild = 'update_child';
  static const String createVisit = 'create_visit';
  static const String updateVisit = 'update_visit';
  static const String commitVisit = 'commit_visit';
}

/// Known conflict error codes returned by `POST /api/v1/sync/push`.
abstract final class SyncErrorCode {
  static const String versionConflict = 'VERSION_CONFLICT';
  static const String duplicateChildNik = 'DUPLICATE_CHILD_NIK';
  static const String duplicateGuardianNik = 'DUPLICATE_GUARDIAN_NIK';
  static const String duplicateImmunizationDose = 'DUPLICATE_IMMUNIZATION_DOSE';
  static const String visitAlreadyCommitted = 'VISIT_ALREADY_COMMITTED';
}

/// Permanently unrecoverable error codes on `rejected` outbox rows.
abstract final class PermanentRejectErrorCode {
  static const String invalidPayload = 'INVALID_PAYLOAD';
  static const String parentDiscarded = 'PARENT_DISCARDED';

  static const Set<String> all = {invalidPayload, parentDiscarded};
}

/// Whether a `rejected` outbox row with [errorCode] may be manually retried.
bool isRetryableRejection(String? errorCode) {
  return errorCode == null || !PermanentRejectErrorCode.all.contains(errorCode);
}
