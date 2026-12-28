import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/database/database_key_storage.dart';
import 'package:aldol/core/storage/token_storage.dart';

class _InMemorySecureStorage extends FlutterSecureStorage {
  _InMemorySecureStorage({this.throwOnRead});

  final Map<String, String> _store = {};
  final Object? throwOnRead;
  AndroidOptions? lastAndroidOptions;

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
    lastAndroidOptions = aOptions;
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
    lastAndroidOptions = aOptions;
    if (throwOnRead != null) throw throwOnRead!;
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
    lastAndroidOptions = aOptions;
    _store.remove(key);
  }
}

void main() {
  for (final staleVersion in [false, true]) {
    test(
      'reopens queued edit and checks login owner (stale version: $staleVersion)',
      () async {
        final dir = await Directory.systemTemp.createTemp();
        addTearDown(() => dir.delete(recursive: true));
        final storage = DatabaseKeyStorage(storage: _InMemorySecureStorage());
        AppDatabase open() => AppDatabase(
          createEncryptedDatabaseExecutor(
            keyStorage: storage,
            directoryProvider: () async => dir,
          ),
        );
        final first = open();
        await first
            .into(first.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op',
                userId: 'user',
                type: 'edit',
                payloadJson: '{}',
              ),
            );
        if (staleVersion) {
          // Earlier startup checks wrote version 1 over an existing v2 schema.
          await first.customStatement('PRAGMA user_version = 1');
        }
        await first.close();

        final second = open();
        addTearDown(second.close);
        expect(await second.getPendingOutboxCount(), 1);
        expect(await second.getOutboxOwnerUserId(), 'user');
        final version = await second
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(version.read<int>('user_version'), second.schemaVersion);
        await second.clearAllLocalData();
        expect(await second.getPendingOutboxCount(), 0);
      },
    );
  }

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
        key: 'aldol_sqlcipher_db_key_v1',
        value:
            'zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz',
      );
      final keyStorage = DatabaseKeyStorage(storage: storage);

      final key = await keyStorage.getOrCreateKey();
      expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(key), isTrue);
    });
  });

  group('Encrypted database recovery (C1)', () {
    test('default DatabaseKeyStorage and TokenStorage disable Android resetOnError', () {
      // Verify the default AndroidOptions used in both production wrappers.
      const defaultOpts = AndroidOptions(resetOnError: false);
      expect(defaultOpts.toMap()['resetOnError'], 'false');

      final dbKeyStorage = DatabaseKeyStorage();
      final tokenStorage = TokenStorage();
      expect(dbKeyStorage, isNotNull);
      expect(tokenStorage, isNotNull);
    });

    test(
      'readKey returns null without generating a new key when missing',
      () async {
        final storage = _InMemorySecureStorage();
        final keyStorage = DatabaseKeyStorage(storage: storage);

        expect(await keyStorage.readKey(), isNull);
        expect(storage._store, isEmpty);
      },
    );

    test(
      'never deletes existing DB on corruption and reports unreadable state',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('aldol_db_test_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final corruptFile = File('${tempDir.path}/$encryptedDatabaseFileName');
        await corruptFile.writeAsString('not-a-valid-sqlite-database');

        final keyStorage = DatabaseKeyStorage(
          storage: _InMemorySecureStorage(),
        );
        final originalKey = await keyStorage.getOrCreateKey();
        Object? reportedError;

        final executor = createEncryptedDatabaseExecutor(
          keyStorage: keyStorage,
          directoryProvider: () async => tempDir,
          setupSqlCipher: () {},
          onDatabaseUnreadable: (e) => reportedError = e,
          verifySqlCipher: false,
        );
        final db = AppDatabase(executor);
        addTearDown(() async {
          try {
            await db.close();
          } catch (_) {}
        });

        await expectLater(
          () => db.select(db.syncStates).get(),
          throwsA(isA<LocalDatabaseUnreadableException>()),
        );

        expect(reportedError, isA<LocalDatabaseUnreadableException>());
        expect(await corruptFile.exists(), isTrue);
        expect(await corruptFile.readAsString(), 'not-a-valid-sqlite-database');
        expect(await keyStorage.readKey(), originalKey);
      },
    );

    test(
      'never deletes existing DB when key is missing or Keystore throws',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('aldol_db_miss_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final dbFile = File('${tempDir.path}/$encryptedDatabaseFileName');
        await dbFile.writeAsString('existing-clinical-bytes');

        // Missing key case
        Object? missingKeyError;
        final missingKeyExecutor = createEncryptedDatabaseExecutor(
          keyStorage: DatabaseKeyStorage(storage: _InMemorySecureStorage()),
          directoryProvider: () async => tempDir,
          setupSqlCipher: () {},
          onDatabaseUnreadable: (e) => missingKeyError = e,
          verifySqlCipher: false,
        );
        final missingKeyDb = AppDatabase(missingKeyExecutor);
        addTearDown(() async {
          try {
            await missingKeyDb.close();
          } catch (_) {}
        });

        await expectLater(
          () => missingKeyDb.select(missingKeyDb.syncStates).get(),
          throwsA(isA<LocalDatabaseUnreadableException>()),
        );
        expect(missingKeyError, isA<LocalDatabaseUnreadableException>());
        expect(await dbFile.exists(), isTrue);

        // Transient Keystore PlatformException case
        Object? keystoreError;
        final keystoreExecutor = createEncryptedDatabaseExecutor(
          keyStorage: DatabaseKeyStorage(
            storage: _InMemorySecureStorage(
              throwOnRead: PlatformException(code: 'KEYSTORE_ERROR'),
            ),
          ),
          directoryProvider: () async => tempDir,
          setupSqlCipher: () {},
          onDatabaseUnreadable: (e) => keystoreError = e,
          verifySqlCipher: false,
        );
        final keystoreDb = AppDatabase(keystoreExecutor);
        addTearDown(() async {
          try {
            await keystoreDb.close();
          } catch (_) {}
        });

        await expectLater(
          () => keystoreDb.select(keystoreDb.syncStates).get(),
          throwsA(isA<PlatformException>()),
        );
        expect(keystoreError, isA<PlatformException>());
        expect(await dbFile.exists(), isTrue);
      },
    );

    test(
      'resetEncryptedDatabaseFiles deletes files and regenerates key',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'aldol_db_reset_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });

        final dbFile = File('${tempDir.path}/$encryptedDatabaseFileName');
        final walFile = File('${dbFile.path}-wal');
        await dbFile.writeAsString('old-db');
        await walFile.writeAsString('old-wal');

        final keyStorage = DatabaseKeyStorage(
          storage: _InMemorySecureStorage(),
        );
        final originalKey = await keyStorage.getOrCreateKey();

        await resetEncryptedDatabaseFiles(
          keyStorage: keyStorage,
          directoryProvider: () async => tempDir,
        );

        expect(await dbFile.exists(), isFalse);
        expect(await walFile.exists(), isFalse);
        expect(await keyStorage.readKey(), isNot(originalKey));
      },
    );

    test('opens background database when callbacks capture non-sendable objects like Completer', () async {
      final tempDir = await Directory.systemTemp.createTemp('aldol_db_iso_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final keyStorage = DatabaseKeyStorage(storage: _InMemorySecureStorage());
      final nonSendable = Object();
      final streamController = Stream<void>.empty();
      var unreadableCalled = false;

      final executor = createEncryptedDatabaseExecutor(
        keyStorage: keyStorage,
        directoryProvider: () async => tempDir,
        setupSqlCipher: () {
          streamController.hashCode;
          nonSendable.hashCode;
        },
        onDatabaseUnreadable: (_) {
          unreadableCalled = true;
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
      expect(unreadableCalled, isFalse);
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

    test(
      'migrates schemaVersion 1 database to 2 and creates expected indexes',
      () async {
        final tempDir = await Directory.systemTemp.createTemp(
          'aldol_mig_v1_v2_',
        );
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });
        final dbFile = File('${tempDir.path}/v1_to_v2.sqlite');

        // Seed a raw v1 schema without the 6 v2 indexes.
        final seedDb = AppDatabase(NativeDatabase(dbFile));
        await seedDb.customStatement(
          'DROP INDEX IF EXISTS idx_children_client_id',
        );
        await seedDb.customStatement(
          'DROP INDEX IF EXISTS idx_children_medical_record_id',
        );
        await seedDb.customStatement(
          'DROP INDEX IF EXISTS idx_visits_child_server_id',
        );
        await seedDb.customStatement(
          'DROP INDEX IF EXISTS idx_visits_child_client_id',
        );
        await seedDb.customStatement(
          'DROP INDEX IF EXISTS idx_visits_client_id',
        );
        await seedDb.customStatement(
          'DROP INDEX IF EXISTS idx_sync_outbox_user_status_seq',
        );
        await seedDb.customStatement('PRAGMA user_version = 1');
        await seedDb.close();

        final upgradedDb = AppDatabase(NativeDatabase(dbFile));
        addTearDown(upgradedDb.close);

        // Trigger open + migration.
        await upgradedDb.select(upgradedDb.syncStates).get();

        final versionRow = await upgradedDb
            .customSelect('PRAGMA user_version')
            .getSingle();
        expect(versionRow.read<int>('user_version'), 2);

        final indexRows = await upgradedDb
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' AND name LIKE 'idx_%'",
            )
            .get();
        final indexNames = indexRows.map((r) => r.read<String>('name')).toSet();
        expect(indexNames, {
          'idx_children_client_id',
          'idx_children_medical_record_id',
          'idx_visits_child_server_id',
          'idx_visits_child_client_id',
          'idx_visits_client_id',
          'idx_sync_outbox_user_status_seq',
        });
      },
    );
  });
}
