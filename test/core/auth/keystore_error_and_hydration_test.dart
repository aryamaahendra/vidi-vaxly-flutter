import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_constants.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_token_storage.dart';

class _ThrowingTokenStorage extends FakeTokenStorage {
  @override
  Future<bool> hasToken() async {
    throw PlatformException(code: 'KEYSTORE_READ_FAILED', message: 'locked');
  }
}

class _FixedConnectivitySource implements ConnectivitySource {
  _FixedConnectivitySource(this.online);
  final bool online;

  @override
  Future<bool> isConnected() async => online;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

const _user = CurrentUser(
  id: 'u1',
  name: 'Bidan Test',
  email: 'bidan@aldol.local',
  role: UserRole.staff,
  status: UserStatus.active,
);

void main() {
  group('Keystore cold-start error handling (C1)', () {
    test('routes TokenStorage PlatformException into SessionBootError instead of crashing', () async {
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(_ThrowingTokenStorage()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          connectivitySourceProvider.overrideWithValue(
            _FixedConnectivitySource(true),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(sessionProvider.notifier);
      await notifier.initFuture;

      final state = container.read(sessionProvider);
      expect(state, isA<SessionBootError>());
    });
  });

  group('Cold-start hydration and online auto-sync (H4)', () {
    test('offline cold-start hydrates pending count, conflict count, and lastSyncedAt without hitting network', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final syncedAt = DateTime.utc(2026, 12, 20, 8, 30);
      await db
          .into(db.syncStates)
          .insert(
            SyncStatesCompanion.insert(
              userId: 'u1',
              lastSyncedAt: Value(syncedAt),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-p1',
              userId: 'u1',
              type: OutboxOpType.createChild,
              status: const Value(OutboxStatus.pending),
              payloadJson: jsonEncode({'name': 'Pending'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-c1',
              userId: 'u1',
              type: OutboxOpType.updateChild,
              status: const Value(OutboxStatus.conflict),
              payloadJson: jsonEncode({'name': 'Conflict'}),
            ),
          );

      var networkCalls = 0;
      final dio = Dio()
        ..httpClientAdapter = _CallbackAdapter((options) async {
          networkCalls++;
          return _json({'hasMore': false});
        });
      final tokenStorage = FakeTokenStorage(token: 'tok-1')
        ..userSnapshot = _user;

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: dio),
          ),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(tokenStorage: tokenStorage, currentUser: _user),
          ),
          connectivitySourceProvider.overrideWithValue(
            _FixedConnectivitySource(false),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(sessionProvider.notifier).initFuture;
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        container.read(sessionProvider),
        const SessionAuthenticated(_user, isOfflineSession: true),
      );
      final syncState = container.read(syncEngineProvider);
      expect(syncState.pendingCount, 1);
      expect(syncState.conflictCount, 1);
      expect(syncState.lastSyncedAt?.toUtc(), syncedAt);
      expect(networkCalls, 0);
    });

    test('verified online cold-start hydrates and auto-syncs even when pending count is zero', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final pullDone = Completer<void>();
      var pullCalled = false;
      final dio = Dio()
        ..httpClientAdapter = _CallbackAdapter((options) async {
          if (options.path.contains('/sync/pull')) {
            pullCalled = true;
            if (!pullDone.isCompleted) pullDone.complete();
            return _json({'hasMore': false, 'nextCursor': 'cur-1'});
          }
          return _json({'results': <dynamic>[]});
        });
      final tokenStorage = FakeTokenStorage(token: 'tok-1');

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: dio),
          ),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(tokenStorage: tokenStorage, currentUser: _user),
          ),
          connectivitySourceProvider.overrideWithValue(
            _FixedConnectivitySource(true),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(sessionProvider.notifier).initFuture;
      await pullDone.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        container.read(sessionProvider),
        const SessionAuthenticated(_user),
      );
      expect(
        pullCalled,
        isTrue,
        reason:
            'syncState=${container.read(syncEngineProvider).status} err=${container.read(syncEngineProvider).errorMessage}',
      );
      expect(container.read(syncEngineProvider).lastSyncedAt, isNotNull);
    });
  });
}
