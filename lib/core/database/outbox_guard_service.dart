import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_storage.dart';
import 'app_database.dart';
import 'database_executor.dart';

/// Describes a non-empty Sync Outbox owned by a previous/current user.
class OutboxGuardConflict {
  const OutboxGuardConflict({
    required this.pendingCount,
    required this.ownerUserId,
  });

  final int pendingCount;
  final String ownerUserId;
}

/// Guards manual Sign Out and cross-user login against silent loss of
/// unsynced clinical records in `sync_outbox`.
class OutboxGuardService {
  const OutboxGuardService({
    required this.database,
    required this.tokenStorage,
  });

  final AppDatabase database;
  final TokenStorage tokenStorage;

  /// Returns the number of unsynced operations blocking manual Sign Out.
  Future<int> getPendingOutboxCount() {
    return database.getPendingOutboxCount();
  }

  /// Returns the `userId` of the last local database owner, checking
  /// `sync_outbox`, `sync_states`, and the cached user snapshot.
  Future<String?> getLastOwnerUserId() async {
    final dbOwner = await database.getOutboxOwnerUserId();
    if (dbOwner != null) return dbOwner;
    final snapshot = await tokenStorage.getUserSnapshot();
    return snapshot?.id;
  }

  /// Checks whether signing in as [newUserId] would collide with another user's
  /// non-empty Sync Outbox. Returns null if safe to proceed.
  Future<OutboxGuardConflict?> checkCrossUserConflict(String newUserId) async {
    final count = await database.getPendingOutboxCount();
    if (count == 0) return null;

    final ownerUserId = await getLastOwnerUserId();
    if (ownerUserId == null || ownerUserId == newUserId) return null;

    return OutboxGuardConflict(pendingCount: count, ownerUserId: ownerUserId);
  }

  /// Clears all local clinical tables, sync outbox, sync checkpoint, and
  /// cached user snapshot.
  Future<void> discardAndClearLocalData() async {
    await database.clearAllLocalData();
    await tokenStorage.clearUserSnapshot();
  }
}

/// Provider for [OutboxGuardService].
final outboxGuardServiceProvider = Provider<OutboxGuardService>((ref) {
  return OutboxGuardService(
    database: ref.watch(appDatabaseProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});
