import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';
import 'database_key_storage.dart';

/// Default filename for the encrypted local SQLite database.
const String encryptedDatabaseFileName = 'vaxly_offline.db';

/// Opens a SQLCipher-encrypted [QueryExecutor] with automatic
/// delete-and-recreate recovery if the database cannot be opened (e.g. key loss
/// or file corruption).
QueryExecutor createEncryptedDatabaseExecutor({
  required DatabaseKeyStorage keyStorage,
  Future<Directory> Function()? directoryProvider,
  void Function()? setupSqlCipher,
  void Function()? onDatabaseRecreated,
}) {
  return LazyDatabase(() async {
    final setupCipher = setupSqlCipher ?? _defaultSetupSqlCipher;
    setupCipher();

    final dir = await (directoryProvider ?? getApplicationDocumentsDirectory)();
    final dbFile = File(p.join(dir.path, encryptedDatabaseFileName));

    var key = await keyStorage.getOrCreateKey();

    // If an existing database file cannot be opened with the current key,
    // delete it and recreate cleanly with a fresh key.
    if (await dbFile.exists()) {
      final isReadable = await _canOpenWithKey(dbFile, key);
      if (!isReadable) {
        await _deleteDatabaseFiles(dbFile);
        key = await keyStorage.regenerateKey();
        onDatabaseRecreated?.call();
      }
    }

    return NativeDatabase.createInBackground(
      dbFile,
      setup: (db) {
        db.execute("PRAGMA key = '$key';");
      },
    );
  });
}

void _defaultSetupSqlCipher() {
  // sqlcipher_flutter_libs bundles libsqlcipher.so on Android.
}

Future<bool> _canOpenWithKey(File dbFile, String key) async {
  NativeDatabase? probe;
  try {
    probe = NativeDatabase(
      dbFile,
      setup: (db) {
        db.execute("PRAGMA key = '$key';");
      },
    );
    await probe.ensureOpen(_NoOpQueryExecutorUser());
    await probe.runSelect('SELECT count(*) FROM sqlite_master;', const []);
    return true;
  } catch (_) {
    return false;
  } finally {
    await probe?.close();
  }
}

Future<void> _deleteDatabaseFiles(File dbFile) async {
  for (final suffix in const ['', '-wal', '-shm']) {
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
