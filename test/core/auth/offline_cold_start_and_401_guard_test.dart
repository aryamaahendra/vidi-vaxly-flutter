import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/database/outbox_guard_service.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/offline_read_helper.dart';
import 'package:aldol/features/auth/presentation/providers/auth_providers.dart';
import 'package:aldol/shared/models/auth_models.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';

class _InMemoryTokenStorage extends TokenStorage {
  String? _token;
  CurrentUser? _snapshot;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> getToken() async => _token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<bool> hasToken() async => _token != null && _token!.isNotEmpty;

  @override
  Future<void> saveUserSnapshot(CurrentUser user) async => _snapshot = user;

  @override
  Future<CurrentUser?> getUserSnapshot() async => _snapshot;

  @override
  Future<void> clearUserSnapshot() async => _snapshot = null;
}

class _FakeConnectivitySource implements ConnectivitySource {
  _FakeConnectivitySource({required bool initialOnline})
    : _online = initialOnline;

  bool _online;
  final _controller = StreamController<bool>.broadcast();

  void emitOnline(bool online) {
    _online = online;
    _controller.add(online);
  }

  @override
  Future<bool> isConnected() async => _online;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void dispose() {
    _controller.close();
  }
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({required super.tokenStorage});

  Future<CurrentUser> Function()? onGetCurrentUser;
  Future<SignInResponse> Function(
    String email,
    String password, {
    bool persistToken,
  })?
  onLogin;

  @override
  Future<CurrentUser> getCurrentUser() async {
    if (onGetCurrentUser != null) return onGetCurrentUser!();
    throw const AppException('No internet connection');
  }

  @override
  Future<SignInResponse> login({
    required String email,
    required String password,
    bool persistToken = true,
  }) async {
    if (onLogin != null) {
      return onLogin!(email, password, persistToken: persistToken);
    }
    throw const AppException('Unconfigured');
  }

  @override
  Future<void> logout() async {
    await tokenStorage.clearToken();
  }
}

CurrentUser _makeUser({required String id, required String email}) {
  return CurrentUser(
    id: id,
    email: email,
    name: 'Staff $id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: const [
      AssignedFacility(
        id: 'fac-1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
      ),
    ],
  );
}

void main() {
  late AppDatabase db;
  late _InMemoryTokenStorage tokenStorage;
  late _FakeConnectivitySource connectivitySource;
  late _FakeAuthRepository authRepository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    tokenStorage = _InMemoryTokenStorage();
    connectivitySource = _FakeConnectivitySource(initialOnline: true);
    authRepository = _FakeAuthRepository(tokenStorage: tokenStorage);
  });

  tearDown(() async {
    connectivitySource.dispose();
    await db.close();
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        connectivitySourceProvider.overrideWithValue(connectivitySource),
        authRepositoryProvider.overrideWithValue(authRepository),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('caches CurrentUser snapshot on online startup and enters offline '
      'session on offline cold-start, then re-verifies on reconnect', () async {
    final user1 = _makeUser(id: 'user-1', email: 'staff1@aldol.local');
    await tokenStorage.saveToken('tok-1');
    authRepository.onGetCurrentUser = () async => user1;

    // 1. Online startup caches snapshot.
    final onlineContainer = makeContainer();
    onlineContainer.read(sessionProvider);
    await onlineContainer.read(sessionProvider.notifier).initFuture;

    expect(
      onlineContainer.read(sessionProvider),
      SessionAuthenticated(user1, isOfflineSession: false),
    );
    expect((await tokenStorage.getUserSnapshot())?.id, 'user-1');

    // 2. Offline cold-start uses cached snapshot.
    connectivitySource.emitOnline(false);
    final offlineContainer = makeContainer();
    offlineContainer.read(connectivityProvider);
    await Future<void>.delayed(Duration.zero);

    offlineContainer.read(sessionProvider);
    await offlineContainer.read(sessionProvider.notifier).initFuture;

    expect(
      offlineContainer.read(sessionProvider),
      SessionAuthenticated(user1, isOfflineSession: true),
    );

    // 3. Reconnect automatically re-verifies session.
    connectivitySource.emitOnline(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(
      offlineContainer.read(sessionProvider),
      SessionAuthenticated(user1, isOfflineSession: false),
    );
  });

  test('401 clears token and pauses sync while preserving Sync Outbox, '
      'and same-user re-auth resumes with original operationId', () async {
    final user1 = _makeUser(id: 'user-1', email: 'staff1@aldol.local');
    await tokenStorage.saveToken('tok-expired');
    await tokenStorage.saveUserSnapshot(user1);

    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-123',
            userId: 'user-1',
            type: 'create_child',
            payloadJson: '{"name":"Budi"}',
          ),
        );

    connectivitySource.emitOnline(false);
    final container = makeContainer();
    container.read(connectivityProvider);
    await Future<void>.delayed(Duration.zero);

    container.read(sessionProvider);
    await container.read(sessionProvider.notifier).initFuture;
    expect(
      container.read(sessionProvider),
      SessionAuthenticated(user1, isOfflineSession: true),
    );

    // Reconnect triggers 401 -> clears token, pauses sync, preserves outbox.
    authRepository.onGetCurrentUser = () async => throw const AppException(
      'Unauthorized',
      statusCode: 401,
      code: AppErrorCode.unauthorized,
    );
    connectivitySource.emitOnline(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(container.read(sessionProvider), const SessionUnauthenticated());
    expect(container.read(syncPausedProvider), isTrue);
    expect(await tokenStorage.hasToken(), isFalse);
    expect(await db.getPendingOutboxCount(), 1);

    // Re-authenticate as same user -> resumes sync, preserves operationId.
    authRepository.onLogin =
        (email, password, {bool persistToken = true}) async {
          if (persistToken) {
            await tokenStorage.saveToken('tok-fresh');
          }
          return SignInResponse(token: 'tok-fresh', user: user1);
        };
    final ok = await container
        .read(authNotifierProvider.notifier)
        .login(email: user1.email, password: 'secret');

    expect(ok, isTrue);
    expect(container.read(syncPausedProvider), isFalse);
    expect(
      container.read(sessionProvider),
      SessionAuthenticated(user1, isOfflineSession: false),
    );
    final rows = await db.select(db.syncOutbox).get();
    expect(rows.single.operationId, 'op-123');
  });

  test('manual sign-out guard detects non-empty outbox and clears local DB '
      'when discarded', () async {
    final user1 = _makeUser(id: 'user-1', email: 'staff1@aldol.local');
    await tokenStorage.saveUserSnapshot(user1);
    await db
        .into(db.syncStates)
        .insert(SyncStatesCompanion.insert(userId: 'user-1'));
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-456',
            userId: 'user-1',
            type: 'create_visit',
            payloadJson: '{}',
          ),
        );

    final container = makeContainer();
    final guard = container.read(outboxGuardServiceProvider);

    expect(await guard.getPendingOutboxCount(), 1);

    await guard.discardAndClearLocalData();

    expect(await guard.getPendingOutboxCount(), 0);
    expect(await db.select(db.syncStates).get(), isEmpty);
    expect(await tokenStorage.getUserSnapshot(), isNull);
  });

  test('cross-user login guard blocks different user when outbox is non-empty '
      'and supports cancel or discard', () async {
    final user2 = _makeUser(id: 'user-2', email: 'staff2@aldol.local');
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-789',
            userId: 'user-1',
            type: 'create_child',
            payloadJson: '{}',
          ),
        );

    authRepository.onLogin =
        (email, password, {bool persistToken = true}) async {
          if (persistToken) {
            await tokenStorage.saveToken('tok-user2');
          }
          return SignInResponse(token: 'tok-user2', user: user2);
        };

    final container = makeContainer();
    container.read(sessionProvider);
    await container.read(sessionProvider.notifier).initFuture;
    final authNotifier = container.read(authNotifierProvider.notifier);

    // Blocked login for user-2: User B's token must NOT be persisted yet.
    final ok = await authNotifier.login(email: user2.email, password: 'pw');
    expect(ok, isFalse);
    expect(await tokenStorage.hasToken(), isFalse);
    expect(authNotifier.pendingConflict?.conflict.ownerUserId, 'user-1');
    expect(authNotifier.pendingConflict?.conflict.pendingCount, 1);

    // Cancel preserves user-1's outbox and leaves tokenStorage empty.
    await authNotifier.cancelCrossUserLogin();
    expect(await tokenStorage.hasToken(), isFalse);
    expect(await db.getPendingOutboxCount(), 1);

    // Retry and confirm discard -> clears outbox, saves token, and authenticates user-2.
    await authNotifier.login(email: user2.email, password: 'pw');
    await authNotifier.confirmDiscardAndLogin();
    expect(await db.getPendingOutboxCount(), 0);
    expect(await tokenStorage.getToken(), 'tok-user2');
    expect(
      container.read(sessionProvider),
      SessionAuthenticated(user2, isOfflineSession: false),
    );
  });

  test('cross-user login with empty outbox silently wipes previous user '
      'cached data before persisting new token', () async {
    final user1 = _makeUser(id: 'user-1', email: 'staff1@aldol.local');
    final user2 = _makeUser(id: 'user-2', email: 'staff2@aldol.local');

    // User 1 had a 401 (no token, but snapshot + sync_states + cachedChildren remain).
    await tokenStorage.saveUserSnapshot(user1);
    await db
        .into(db.syncStates)
        .insert(SyncStatesCompanion.insert(userId: 'user-1'));
    await db
        .into(db.cachedChildren)
        .insert(
          CachedChildrenCompanion.insert(
            localId: 'child-1',
            fullName: 'Budi',
            rawJson: '{"id":"child-1"}',
          ),
        );

    authRepository.onLogin =
        (email, password, {bool persistToken = true}) async {
          if (persistToken) {
            await tokenStorage.saveToken('tok-user2');
          }
          return SignInResponse(token: 'tok-user2', user: user2);
        };

    final container = makeContainer();
    container.read(sessionProvider);
    await container.read(sessionProvider.notifier).initFuture;

    final ok = await container
        .read(authNotifierProvider.notifier)
        .login(email: user2.email, password: 'pw');

    expect(ok, isTrue);
    expect(await tokenStorage.getToken(), 'tok-user2');
    expect(await db.select(db.syncStates).get(), isEmpty);
    expect(await db.select(db.cachedChildren).get(), isEmpty);
    expect(
      container.read(sessionProvider),
      SessionAuthenticated(user2, isOfflineSession: false),
    );
  });

  test('SessionNotifier.logout always clears token, snapshot, and pauses sync '
      'even if server logout fails', () async {
    final user1 = _makeUser(id: 'user-1', email: 'staff1@aldol.local');
    await tokenStorage.saveToken('tok-1');
    await tokenStorage.saveUserSnapshot(user1);
    authRepository.onGetCurrentUser = () async => user1;

    final container = makeContainer();
    container.read(sessionProvider);
    await container.read(sessionProvider.notifier).initFuture;
    await Future<void>.delayed(Duration.zero);

    await container.read(sessionProvider.notifier).logout();

    expect(await tokenStorage.hasToken(), isFalse);
    expect(await tokenStorage.getUserSnapshot(), isNull);
    expect(container.read(syncPausedProvider), isTrue);
    expect(container.read(sessionProvider), const SessionUnauthenticated());
  });

  test(
    'SessionAuthenticated equality includes user profile and facilities',
    () {
      const userA = CurrentUser(
        id: 'user-1',
        name: 'Staff A',
        email: 'a@aldol.local',
        role: UserRole.staff,
        status: UserStatus.active,
        facilities: [
          AssignedFacility(
            id: 'fac-1',
            name: 'Posyandu A',
            type: FacilityType.posyandu,
          ),
        ],
      );
      const userB = CurrentUser(
        id: 'user-1',
        name: 'Staff A Updated',
        email: 'a@aldol.local',
        role: UserRole.staff,
        status: UserStatus.active,
        facilities: [
          AssignedFacility(
            id: 'fac-2',
            name: 'Posyandu B',
            type: FacilityType.posyandu,
          ),
        ],
      );

      expect(
        const SessionAuthenticated(userA) == const SessionAuthenticated(userB),
        isFalse,
      );
    },
  );

  test(
    'SessionNotifier awaits initial connectivity check on cold start',
    () async {
      final user1 = _makeUser(id: 'user-1', email: 'staff1@aldol.local');
      await tokenStorage.saveToken('tok-1');
      await tokenStorage.saveUserSnapshot(user1);

      final delayedSource = _DelayedConnectivitySource(
        connected: false,
        delay: const Duration(milliseconds: 30),
      );
      addTearDown(delayedSource.dispose);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          connectivitySourceProvider.overrideWithValue(delayedSource),
          authRepositoryProvider.overrideWithValue(authRepository),
        ],
      );
      addTearDown(container.dispose);

      container.read(sessionProvider);
      await container.read(sessionProvider.notifier).initFuture;
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(
        container.read(sessionProvider),
        SessionAuthenticated(user1, isOfflineSession: true),
      );
    },
  );

  test(
    'isNetworkOrTimeoutError handles unknown DioException with SocketException',
    () {
      final options = RequestOptions(path: '/test');
      final socketErr = DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        error: const SocketException('Network unreachable'),
      );
      final withResponse = DioException(
        requestOptions: options,
        type: DioExceptionType.unknown,
        response: Response(requestOptions: options, statusCode: 500),
        error: const SocketException('Reset'),
      );

      expect(isNetworkOrTimeoutError(socketErr), isTrue);
      expect(isNetworkOrTimeoutError(withResponse), isFalse);
    },
  );
}

class _DelayedConnectivitySource implements ConnectivitySource {
  _DelayedConnectivitySource({required this.connected, required this.delay});

  final bool connected;
  final Duration delay;
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> isConnected() async {
    await Future<void>.delayed(delay);
    return connected;
  }

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void dispose() {
    _controller.close();
  }
}
