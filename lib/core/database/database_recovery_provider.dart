import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database_executor.dart';
import 'database_key_storage.dart';

/// Recovery state exposed when the encrypted local database fails to open.
class DatabaseRecoveryState {
  const DatabaseRecoveryState.ok() : isUnreadable = false, error = null;

  const DatabaseRecoveryState.unreadable({this.error}) : isUnreadable = true;

  final bool isUnreadable;
  final Object? error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DatabaseRecoveryState &&
          other.isUnreadable == isUnreadable &&
          other.error == error);

  @override
  int get hashCode => Object.hash(isUnreadable, error);
}

/// Tracks whether the encrypted local DB was recreated after confirmed reset
/// and therefore requires a fresh bootstrap pull when online.
class DatabaseRecreatedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markRecreated() => state = true;

  void clear() => state = false;
}

final databaseRecreatedProvider =
    NotifierProvider<DatabaseRecreatedNotifier, bool>(
      DatabaseRecreatedNotifier.new,
    );

/// Tracks whether the AppShell should display a visible post-reset notice.
///
/// Separate from [databaseRecreatedProvider] so clearing the bootstrap flag on
/// cold-start does not swallow the warning toast before `AppShell` mounts.
class DatabaseResetNoticeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void markPending() => state = true;

  void clear() => state = false;
}

final databaseResetNoticeProvider =
    NotifierProvider<DatabaseResetNoticeNotifier, bool>(
      DatabaseResetNoticeNotifier.new,
    );

/// Tracks unreadable local encrypted database errors and exposes explicit
/// Retry and confirmed Reset Local Data recovery operations.
class DatabaseRecoveryNotifier extends Notifier<DatabaseRecoveryState> {
  @override
  DatabaseRecoveryState build() => const DatabaseRecoveryState.ok();

  void markUnreadable(Object error) {
    state = DatabaseRecoveryState.unreadable(error: error);
  }

  void clear() {
    state = const DatabaseRecoveryState.ok();
  }

  /// Re-attempts opening the existing encrypted database without deleting data.
  ///
  /// Keeps [state] unreadable during the probe so the router does not navigate
  /// away from the recovery screen mid-retry. Returns `true` only after the
  /// database opens cleanly.
  Future<bool> retryOpen() async {
    ref.invalidate(databaseExecutorProvider);
    try {
      final db = ref.read(appDatabaseProvider);
      await db.customSelect('SELECT 1;').get();
      if (!ref.mounted) return false;
      state = const DatabaseRecoveryState.ok();
      return true;
    } catch (e) {
      if (!ref.mounted) return false;
      state = DatabaseRecoveryState.unreadable(error: e);
      return false;
    }
  }

  /// Deletes existing database files, regenerates the encryption key,
  /// invalidates the closed executor, marks the database as recreated (and
  /// schedules a visible post-reset notice), then clears the recovery gate so
  /// fresh bootstrap can run online.
  Future<void> resetLocalDatabase() async {
    final oldDb = ref.read(appDatabaseProvider);
    try {
      await oldDb.close();
    } catch (_) {
      // Closing an already-failed LazyDatabase may throw; continue with reset.
    }
    if (!ref.mounted) return;
    await resetEncryptedDatabaseFiles(
      keyStorage: ref.read(databaseKeyStorageProvider),
      directoryProvider: ref.read(databaseDirectoryProvider),
    );
    if (!ref.mounted) return;
    // Invalidate before marking recreated so SyncEngine's synchronous listener
    // opens the fresh recreated database instead of the closed old instance.
    ref.invalidate(databaseExecutorProvider);
    ref.read(databaseResetNoticeProvider.notifier).markPending();
    ref.read(databaseRecreatedProvider.notifier).markRecreated();
    state = const DatabaseRecoveryState.ok();
  }
}

final databaseRecoveryProvider =
    NotifierProvider<DatabaseRecoveryNotifier, DatabaseRecoveryState>(
      DatabaseRecoveryNotifier.new,
    );
