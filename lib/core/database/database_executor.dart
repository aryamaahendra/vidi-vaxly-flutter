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

/// Opens a SQLCipher-encrypted [QueryExecutor] with automatic
/// delete-and-recreate recovery if the database cannot be opened due to
/// confirmed key loss or file corruption.
QueryExecutor createEncryptedDatabaseExecutor({
  required DatabaseKeyStorage keyStorage,
  Future<Directory> Function()? directoryProvider,
  void Function()? setupSqlCipher,
  void Function()? onDatabaseRecreated,
  @visibleForTesting bool verifySqlCipher = true,
}) {
  return LazyDatabase(() async {
    final setupCipher = setupSqlCipher ?? _defaultSetupSqlCipher;
    setupCipher();

    final dir = await (directoryProvider ?? getApplicationDocumentsDirectory)();
    final dbFile = File(p.join(dir.path, encryptedDatabaseFileName));

    var key = await keyStorage.getOrCreateKey();
    _assertValidHexKey(key);

    // If an existing database file cannot be opened with the current key due to
    // confirmed corruption/wrong key, delete it and recreate cleanly.
    if (await dbFile.exists()) {
      final isReadable = await _canOpenWithKey(
        dbFile,
        key,
        verifySqlCipher: verifySqlCipher,
      );
      if (!isReadable) {
        await _deleteDatabaseFiles(dbFile);
        key = await keyStorage.regenerateKey();
        _assertValidHexKey(key);
        onDatabaseRecreated?.call();
      }
    }

    return _openBackgroundDatabase(
      dbFile,
      key,
      verifySqlCipher: verifySqlCipher,
    );
  });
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

/// Tracks whether the encrypted local DB was recreated after key loss or
/// corruption and therefore requires a fresh bootstrap pull when online.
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

/// Testable database executor seam.
///
/// Override this provider in tests with `NativeDatabase.memory()` to run
/// against real SQLite without requiring native SQLCipher libraries.
final databaseExecutorProvider = Provider<QueryExecutor>((ref) {
  final keyStorage = ref.watch(databaseKeyStorageProvider);
  return createEncryptedDatabaseExecutor(
    keyStorage: keyStorage,
    onDatabaseRecreated: () =>
        ref.read(databaseRecreatedProvider.notifier).markRecreated(),
  );
});

/// Singleton [AppDatabase] provider backed by [databaseExecutorProvider].
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final executor = ref.watch(databaseExecutorProvider);
  final db = AppDatabase(executor);
  ref.onDispose(db.close);
  return db;
});
