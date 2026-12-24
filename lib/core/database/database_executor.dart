import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';
import 'database_key_storage.dart';

/// Default filename for the encrypted local SQLite database.
const String encryptedDatabaseFileName = 'aldol_offline.db';

/// Error thrown when an existing local encrypted database cannot be opened
/// and requires explicit Staff recovery (Retry or confirmed Reset Local Data).
class LocalDatabaseUnreadableException implements Exception {
  const LocalDatabaseUnreadableException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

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

/// Opens a SQLCipher-encrypted [QueryExecutor] without silently deleting an
/// existing database on Keystore errors, missing keys, or corruption.
///
/// On true first-run (no database file on disk), a fresh 256-bit key is
/// generated and persisted. If an existing file cannot be opened,
/// [onDatabaseUnreadable] is invoked and an exception is thrown so the app
/// can gate on the explicit Local Database Recovery screen.
QueryExecutor createEncryptedDatabaseExecutor({
  required DatabaseKeyStorage keyStorage,
  Future<Directory> Function()? directoryProvider,
  void Function()? setupSqlCipher,
  void Function(Object error)? onDatabaseUnreadable,
  @visibleForTesting bool verifySqlCipher = true,
}) {
  return LazyDatabase(() async {
    final setupCipher = setupSqlCipher ?? _defaultSetupSqlCipher;
    setupCipher();

    final dir = await (directoryProvider ?? getApplicationDocumentsDirectory)();
    final dbFile = File(p.join(dir.path, encryptedDatabaseFileName));

    final fileExists = await dbFile.exists();
    final String key;
    if (fileExists) {
      final String? existingKey;
      try {
        existingKey = await keyStorage.readKey();
      } catch (e) {
        onDatabaseUnreadable?.call(e);
        rethrow;
      }
      if (existingKey == null) {
        final error = LocalDatabaseUnreadableException(
          'Database encryption key is missing while local database exists.',
        );
        onDatabaseUnreadable?.call(error);
        throw error;
      }
      key = existingKey;
      _assertValidHexKey(key);

      final bool isReadable;
      try {
        isReadable = await _canOpenWithKey(
          dbFile,
          key,
          verifySqlCipher: verifySqlCipher,
        );
      } catch (e) {
        onDatabaseUnreadable?.call(e);
        rethrow;
      }
      if (!isReadable) {
        final error = LocalDatabaseUnreadableException(
          'Existing local encrypted database could not be opened.',
        );
        onDatabaseUnreadable?.call(error);
        throw error;
      }
    } else {
      try {
        key = await keyStorage.getOrCreateKey();
      } catch (e) {
        onDatabaseUnreadable?.call(e);
        rethrow;
      }
      _assertValidHexKey(key);
    }

    return _openBackgroundDatabase(
      dbFile,
      key,
      verifySqlCipher: verifySqlCipher,
    );
  });
}

/// Deletes existing local database files and regenerates a fresh SQLCipher key.
///
/// Must only be invoked after explicit destructive user confirmation.
Future<void> resetEncryptedDatabaseFiles({
  required DatabaseKeyStorage keyStorage,
  Future<Directory> Function()? directoryProvider,
}) async {
  final dir = await (directoryProvider ?? getApplicationDocumentsDirectory)();
  final dbFile = File(p.join(dir.path, encryptedDatabaseFileName));
  await _deleteDatabaseFiles(dbFile);
  await keyStorage.regenerateKey();
}

void _assertValidHexKey(String key) {
  if (!DatabaseKeyStorage.validHexKeyPattern.hasMatch(key)) {
    throw ArgumentError.value(
      key,
      'key',
      'SQLCipher key must be a 64-character hexadecimal string.',
    );
  }
}

void _applySqlCipherKey(
  dynamic db,
  String key, {
  required bool verifySqlCipher,
}) {
  _assertValidHexKey(key);
  db.execute('PRAGMA key = "x\'$key\'";');
  if (verifySqlCipher) {
    final result = db.select('PRAGMA cipher_version;');
    final version = result.isNotEmpty
        ? result.first.values.first?.toString().trim()
        : null;
    if (version == null || version.isEmpty) {
      throw StateError(
        'SQLCipher is not active (PRAGMA cipher_version returned empty). '
        'Refusing to open clinical database in plaintext.',
      );
    }
  }
}

/// Top-level helper so the `setup` closure only captures [key] (`String`) and
/// [verifySqlCipher] (`bool`), and does not inherit the outer [LazyDatabase]
/// closure context (which holds non-sendable Riverpod `Ref` / `dart:async` objects).
QueryExecutor _openBackgroundDatabase(
  File dbFile,
  String key, {
  required bool verifySqlCipher,
}) {
  return NativeDatabase.createInBackground(
    dbFile,
    setup: (db) {
      _applySqlCipherKey(db, key, verifySqlCipher: verifySqlCipher);
    },
  );
}

void _defaultSetupSqlCipher() {
  // sqlcipher_flutter_libs bundles libsqlcipher.so on Android.
}

bool _isConfirmedCorruptionOrWrongKeyError(Object error) {
  if (error is SqliteException) {
    // 26 == SQLITE_NOTADB (file is not a database / wrong SQLCipher key).
    if (error.resultCode == 26 || (error.extendedResultCode & 0xFF) == 26) {
      return true;
    }
    final msg = error.message.toLowerCase();
    return msg.contains('file is not a database') ||
        msg.contains('not a database') ||
        msg.contains('hmac');
  }
  return false;
}

Future<bool> _canOpenWithKey(
  File dbFile,
  String key, {
  required bool verifySqlCipher,
}) async {
  NativeDatabase? probe;
  try {
    probe = NativeDatabase(
      dbFile,
      setup: (db) {
        _applySqlCipherKey(db, key, verifySqlCipher: verifySqlCipher);
      },
    );
    await probe.ensureOpen(_NoOpQueryExecutorUser());
    await probe.runSelect('SELECT count(*) FROM sqlite_master;', const []);
    return true;
  } catch (e) {
    // Only delete-and-recreate on confirmed corruption or wrong-key errors.
    // Transient errors (SQLITE_BUSY, I/O, missing SQLCipher) must rethrow.
    if (_isConfirmedCorruptionOrWrongKeyError(e)) {
      return false;
    }
    rethrow;
  } finally {
    await probe?.close();
  }
}

Future<void> _deleteDatabaseFiles(File dbFile) async {
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    final file = File('${dbFile.path}$suffix');
    if (await file.exists()) {
      await file.delete();
    }
  }
}

class _NoOpQueryExecutorUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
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
/// cold-start does not swallow the warning toast before [AppShell] mounts.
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

/// Provides the directory containing the local encrypted SQLite database.
final databaseDirectoryProvider = Provider<Future<Directory> Function()>((ref) {
  return getApplicationDocumentsDirectory;
});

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
  /// Returns `true` if the database opened cleanly.
  Future<bool> retryOpen() async {
    state = const DatabaseRecoveryState.ok();
    ref.invalidate(databaseExecutorProvider);
    try {
      final db = ref.read(appDatabaseProvider);
      await db.customSelect('SELECT 1;').get();
      if (!ref.mounted) return false;
      return !state.isUnreadable;
    } catch (e) {
      if (!ref.mounted) return false;
      if (!state.isUnreadable) {
        state = DatabaseRecoveryState.unreadable(error: e);
      }
      return false;
    }
  }

  /// Deletes existing database files, regenerates the encryption key, marks the
  /// database as recreated (and schedules a visible post-reset notice), then
  /// clears the recovery gate so fresh bootstrap can run online.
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
    ref.read(databaseRecreatedProvider.notifier).markRecreated();
    ref.read(databaseResetNoticeProvider.notifier).markPending();
    ref.invalidate(databaseExecutorProvider);
    state = const DatabaseRecoveryState.ok();
  }
}

final databaseRecoveryProvider =
    NotifierProvider<DatabaseRecoveryNotifier, DatabaseRecoveryState>(
      DatabaseRecoveryNotifier.new,
    );

/// Testable database executor seam.
///
/// Override this provider in tests with `NativeDatabase.memory()` to run
/// against real SQLite without requiring native SQLCipher libraries.
final databaseExecutorProvider = Provider<QueryExecutor>((ref) {
  final keyStorage = ref.watch(databaseKeyStorageProvider);
  final directoryProvider = ref.watch(databaseDirectoryProvider);
  return createEncryptedDatabaseExecutor(
    keyStorage: keyStorage,
    directoryProvider: directoryProvider,
    onDatabaseUnreadable: (error) {
      if (ref.mounted) {
        ref.read(databaseRecoveryProvider.notifier).markUnreadable(error);
      }
    },
  );
});

/// Singleton [AppDatabase] provider backed by [databaseExecutorProvider].
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final executor = ref.watch(databaseExecutorProvider);
  final db = AppDatabase(executor);
  ref.onDispose(db.close);
  return db;
});
