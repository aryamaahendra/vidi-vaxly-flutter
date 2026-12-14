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

    test('rejects non-hex 64-char key and regenerates valid hex key', () async {
      final storage = _InMemorySecureStorage();
      await storage.write(
        key: 'vaxly_sqlcipher_db_key_v1',
        value:
            'zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz',
      );
      final keyStorage = DatabaseKeyStorage(storage: storage);

      final key = await keyStorage.getOrCreateKey();
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(key), isTrue);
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
        verifySqlCipher: false,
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

    test('opens background database when callbacks capture non-sendable objects like Completer', () async {
      final tempDir = await Directory.systemTemp.createTemp('vaxly_db_iso_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final keyStorage = DatabaseKeyStorage(storage: _InMemorySecureStorage());
      // Simulate a non-sendable dart:async object (like Riverpod Ref's internal
      // state) captured by onDatabaseRecreated in databaseExecutorProvider.
      final nonSendable = Object();
      final streamController = Stream<void>.empty();
      var recreatedCalled = false;

      final executor = createEncryptedDatabaseExecutor(
        keyStorage: keyStorage,
        directoryProvider: () async => tempDir,
        setupSqlCipher: () {
          // Reference non-sendable stream in outer scope
          streamController.hashCode;
          nonSendable.hashCode;
        },
        onDatabaseRecreated: () {
          recreatedCalled = true;
        },
        verifySqlCipher: false,
      );
      final db = AppDatabase(executor);
      addTearDown(db.close);

      await db
          .into(db.syncStates)
          .insert(SyncStatesCompanion.insert(userId: 'isolate-user'));

      final row = await (db.select(
        db.syncStates,
      )..where((t) => t.userId.equals('isolate-user'))).getSingle();

      expect(row.userId, 'isolate-user');
      expect(recreatedCalled, isFalse);
    });

    test('clearSyncedClinicalDataPreservingOutbox protects parent childId and childClientId', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'local-protected-1',
              serverId: const Value('server-child-1'),
              fullName: 'Protected By ServerId',
              rawJson: '{"id":"server-child-1"}',
            ),
          );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'local-protected-2',
              clientId: const Value('client-child-2'),
              fullName: 'Protected By ClientId',
              rawJson: '{"clientId":"client-child-2"}',
            ),
          );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'local-unreferenced',
              serverId: const Value('server-child-other'),
              fullName: 'Unreferenced Child',
              rawJson: '{"id":"server-child-other"}',
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-visit-1',
              userId: 'user-1',
              type: 'create_visit',
              targetClientId: const Value('visit-client-1'),
              payloadJson: '{"childId":"server-child-1","childClientId":"client-child-2"}',
            ),
          );

      await db.clearSyncedClinicalDataPreservingOutbox();

      final remaining = await db.select(db.cachedChildren).get();
      expect(remaining.map((c) => c.localId).toSet(), {
        'local-protected-1',
        'local-protected-2',
      });
    });
  });
}
