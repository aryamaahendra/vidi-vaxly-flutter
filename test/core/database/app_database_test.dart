import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/database/database_key_storage.dart';

class _InMemorySecureStorage extends FlutterSecureStorage {
  _InMemorySecureStorage();

  final Map<String, String> _store = {};

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store[key];
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

void main() {
  group('AppDatabase (NativeDatabase.memory)', () {
    test(
      'persists and queries SyncState via databaseExecutorProvider',
      () async {
        final container = ProviderContainer(
          overrides: [
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
          ],
        );
        addTearDown(container.dispose);

        final db = container.read(appDatabaseProvider);

        await db
            .into(db.syncStates)
            .insert(
              SyncStatesCompanion.insert(
                userId: 'user-1',
                cursor: const Value('cursor-abc'),
              ),
            );

        final row = await (db.select(
          db.syncStates,
        )..where((t) => t.userId.equals('user-1'))).getSingleOrNull();

        expect(row, isNotNull);
        expect(row!.userId, 'user-1');
        expect(row.cursor, 'cursor-abc');
        expect(row.resetPending, isFalse);
      },
    );
  });

  group('DatabaseKeyStorage', () {
    test('generates a 256-bit hex key once and persists it', () async {
      final storage = _InMemorySecureStorage();
      final keyStorage = DatabaseKeyStorage(storage: storage);

      final key1 = await keyStorage.getOrCreateKey();
      final key2 = await keyStorage.getOrCreateKey();

      expect(key1.length, 64);
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(key1), isTrue);
      expect(key2, key1);

      final regenerated = await keyStorage.regenerateKey();
      expect(regenerated.length, 64);
      expect(regenerated, isNot(key1));
    });
  });

  group('Encrypted database recovery', () {
    test('deletes and recreates corrupted database without crashing', () async {
      final tempDir = await Directory.systemTemp.createTemp('vaxly_db_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final corruptFile = File('${tempDir.path}/$encryptedDatabaseFileName');
      await corruptFile.writeAsString('not-a-valid-sqlite-database');

      final keyStorage = DatabaseKeyStorage(storage: _InMemorySecureStorage());
      final originalKey = await keyStorage.getOrCreateKey();

      final executor = createEncryptedDatabaseExecutor(
        keyStorage: keyStorage,
        directoryProvider: () async => tempDir,
        setupSqlCipher: () {},
      );
      final db = AppDatabase(executor);
      addTearDown(db.close);

      await db
          .into(db.syncStates)
          .insert(SyncStatesCompanion.insert(userId: 'recovered-user'));

      final row = await (db.select(
        db.syncStates,
      )..where((t) => t.userId.equals('recovered-user'))).getSingle();

      expect(row.userId, 'recovered-user');
      expect(await keyStorage.getOrCreateKey(), isNot(originalKey));
    });
  });
}
