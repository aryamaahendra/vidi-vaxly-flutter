import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_state.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_token_storage.dart';

class _NoOpSyncEngine extends SyncEngine {
  @override
  SyncEngineState build() => const SyncEngineState();

  @override
  Future<void> hydrateFromDb() async {}

  @override
  Future<void> syncNow({bool bypassBackoff = false}) async {}

  @override
  Future<void> triggerBootstrap() async {}

  @override
  void cancelActiveSync() {}

  @override
  Future<void> cancelAndAwaitSync() async {}
}

void main() {
  late FakeTokenStorage tokenStorage;
  late FakeAuthRepository authRepository;

  setUp(() {
    tokenStorage = FakeTokenStorage();
    authRepository = FakeAuthRepository(tokenStorage: tokenStorage);
  });

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        syncEngineProvider.overrideWith(_NoOpSyncEngine.new),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(authRepository),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test(
    'Initial state is unauthenticated when no stored token exists',
    () async {
      final container = createContainer();

      expect(container.read(sessionProvider), const SessionUnknown());
      await container.read(sessionProvider.notifier).initFuture;

      expect(container.read(sessionProvider), const SessionUnauthenticated());
    },
  );

  test('Initial state becomes authenticated when stored token validates with ACTIVE STAFF', () async {
    await tokenStorage.saveToken('valid_token');
    final container = createContainer();

    await container.read(sessionProvider.notifier).initFuture;

    final state = container.read(sessionProvider);
    expect(state, isA<SessionAuthenticated>());
    final authState = state as SessionAuthenticated;
    expect(authState.user.email, 'staff@aldol.local');
  });

  test('Cold-start network error transitions to SessionBootError without wiping token', () async {
    await tokenStorage.saveToken('valid_token');
    authRepository.shouldFailStartup = true;
    authRepository.startupException = const AppException(
      'No internet connection. Please check your network and try again.',
      code: AppErrorCode.networkError,
    );

    final container = createContainer();
    await container.read(sessionProvider.notifier).initFuture;

    final state = container.read(sessionProvider);
    expect(state, isA<SessionBootError>());
    // Stored token MUST be preserved
    expect(await tokenStorage.hasToken(), isTrue);

    // Retrying after network returns restores authenticated state
    authRepository.shouldFailStartup = false;
    await container.read(sessionProvider.notifier).retryStartupCheck();

    expect(container.read(sessionProvider), isA<SessionAuthenticated>());
  });

  test('Cold-start 5xx server error transitions to SessionBootError without wiping token', () async {
    await tokenStorage.saveToken('valid_token');
    authRepository.shouldFailStartup = true;
    authRepository.startupException = const AppException(
      'Server error. Please try again later.',
      code: AppErrorCode.internalError,
      statusCode: 500,
    );

    final container = createContainer();
    await container.read(sessionProvider.notifier).initFuture;

    final state = container.read(sessionProvider);
    expect(state, isA<SessionBootError>());
    expect(await tokenStorage.hasToken(), isTrue);

    // Retrying after server returns restores authenticated state
    authRepository.shouldFailStartup = false;
    await container.read(sessionProvider.notifier).retryStartupCheck();

    expect(container.read(sessionProvider), isA<SessionAuthenticated>());
  });

  test('Cold-start 401 error performs sign-out, wipes token, and sets unauthenticated', () async {
    await tokenStorage.saveToken('expired_token');
    authRepository.shouldFailStartup = true;
    authRepository.startupException = const AppException(
      'Unauthorized',
      code: AppErrorCode.unauthorized,
      statusCode: 401,
    );

    final container = createContainer();
    await container.read(sessionProvider.notifier).initFuture;

    expect(container.read(sessionProvider), const SessionUnauthenticated());
    expect(await tokenStorage.hasToken(), isFalse);
    expect(authRepository.logoutCallCount, 1);
  });

  test(
    'Cold-start 403 / ineligible error wipes token and sets unauthenticated',
    () async {
      await tokenStorage.saveToken('forbidden_token');
      authRepository.shouldFailStartup = true;
      authRepository.startupException = const AppException(
        'Access restricted to active clinical staff and administrators.',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );

      final container = createContainer();
      await container.read(sessionProvider.notifier).initFuture;

      expect(container.read(sessionProvider), const SessionUnauthenticated());
      expect(await tokenStorage.hasToken(), isFalse);
    },
  );

  test('Cold-start unexpected exception preserves token and transitions to SessionBootError', () async {
    await tokenStorage.saveToken('valid_token');
    authRepository.shouldFailStartup = true;
    authRepository.startupException = const AppException(
      'Something unexpected occurred',
      code: AppErrorCode.unknown,
    );

    final container = createContainer();
    await container.read(sessionProvider.notifier).initFuture;

    final state = container.read(sessionProvider);
    expect(state, isA<SessionBootError>());
    expect(await tokenStorage.hasToken(), isTrue);
  });

  test('Logout wipes token and sets unauthenticated', () async {
    await tokenStorage.saveToken('active_token');
    final container = createContainer();
    await container.read(sessionProvider.notifier).initFuture;

    expect(container.read(sessionProvider), isA<SessionAuthenticated>());

    await container.read(sessionProvider.notifier).logout();

    expect(container.read(sessionProvider), const SessionUnauthenticated());
    expect(await tokenStorage.hasToken(), isFalse);
  });
}
