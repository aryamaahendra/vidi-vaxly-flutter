import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/user.dart';
import '../connectivity/connectivity_provider.dart';
import '../database/database_executor.dart';
import '../errors/app_exception.dart';
import '../storage/token_storage.dart';
import '../sync/sync_engine.dart';
import '../../shared/repositories/auth_repository.dart';

/// Sealed class representing the 4 states of the session lifecycle.
sealed class SessionState {
  const SessionState();
}

/// App is reading stored credentials or performing startup check.
final class SessionUnknown extends SessionState {
  const SessionUnknown();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SessionUnknown;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// User has no active session or session expired/revoked.
final class SessionUnauthenticated extends SessionState {
  const SessionUnauthenticated();

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is SessionUnauthenticated;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// User has an active, valid session verified against `/api/v1/auth/me`,
/// or an offline session backed by a cached verified snapshot.
final class SessionAuthenticated extends SessionState {
  const SessionAuthenticated(this.user, {this.isOfflineSession = false});

  final CurrentUser user;
  final bool isOfflineSession;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionAuthenticated &&
          other.user == user &&
          other.isOfflineSession == isOfflineSession);

  @override
  int get hashCode => Object.hash(runtimeType, user, isOfflineSession);
}

/// Transient network error during cold-start startup validation.
///
/// Preserves stored token so user can retry or sign out.
final class SessionBootError extends SessionState {
  const SessionBootError(this.message, {this.error});

  final String message;
  final Object? error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionBootError &&
          other.message == message &&
          other.error == error);

  @override
  int get hashCode => Object.hash(runtimeType, message, error);
}

/// Manages application-wide session status read by router, home, and profile.
///
/// Written by login, logout, startup check, and token expiration handlers.
class SessionNotifier extends Notifier<SessionState> {
  Future<void>? _initFuture;
  int _sessionEpoch = 0;

  /// Exposed future for testing and awaiting startup initialization.
  Future<void>? get initFuture => _initFuture;

  @override
  SessionState build() {
    ref.listen<ConnectivityState>(connectivityProvider, (prev, next) {
      final becameOnline =
          next.isEffectivelyOnline && !(prev?.isEffectivelyOnline ?? false);
      if (!becameOnline) return;

      final current = state;
      if (current is SessionAuthenticated && current.isOfflineSession) {
        reverifyOfflineSession();
      } else if (current is SessionBootError) {
        retryStartupCheck();
      }
    });

    _initFuture = _initSession();
    return const SessionUnknown();
  }

  Future<void> _initSession() async {
    final startEpoch = _sessionEpoch;
    final tokenStorage = ref.read(tokenStorageProvider);
    final bool hasToken;
    try {
      hasToken = await tokenStorage.hasToken();
    } catch (e) {
      if (!ref.mounted || _sessionEpoch != startEpoch) return;
      state = SessionBootError(e.toString(), error: e);
      return;
    }

    if (!ref.mounted || _sessionEpoch != startEpoch) return;

    if (!hasToken) {
      state = const SessionUnauthenticated();
      return;
    }

    await retryStartupCheck();
  }

  /// Retries cold-start session validation against `/api/v1/auth/me`.
  Future<void> retryStartupCheck() async {
    final startEpoch = _sessionEpoch;
    state = const SessionUnknown();

    await ref.read(connectivityProvider.notifier).ensureInitialized();
    if (!ref.mounted || _sessionEpoch != startEpoch) return;

    final isOnline = ref.read(connectivityProvider).isEffectivelyOnline;
    if (!isOnline) {
      final cachedUser = await ref.read(tokenStorageProvider).getUserSnapshot();
      if (!ref.mounted || _sessionEpoch != startEpoch) return;
      if (cachedUser != null) {
        state = SessionAuthenticated(cachedUser, isOfflineSession: true);
        unawaited(ref.read(syncEngineProvider.notifier).hydrateFromDb());
        return;
      }
      state = const SessionBootError(
        'No internet connection',
        error: AppException(
          'No internet connection',
          code: AppErrorCode.networkError,
        ),
      );
      return;
    }

    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      if (!ref.mounted || _sessionEpoch != startEpoch) return;
      await ref.read(tokenStorageProvider).saveUserSnapshot(user);
      if (!ref.mounted) return;
      state = SessionAuthenticated(user);
      final engine = ref.read(syncEngineProvider.notifier);
      // If the encrypted local DB was recreated after confirmed reset, trigger
      // a fresh bootstrap pull now that the session is verified online.
      if (ref.read(databaseRecreatedProvider) &&
          ref.read(connectivityProvider).isEffectivelyOnline) {
        ref.read(databaseRecreatedProvider.notifier).clear();
        unawaited(engine.triggerBootstrap());
      } else {
        unawaited(_hydrateAndSyncOnline(engine));
      }
    } on AppException catch (e) {
      if (!ref.mounted) return;
      final isAuthIneligible =
          e.statusCode == 401 ||
          e.statusCode == 403 ||
          e.code == AppErrorCode.unauthorized ||
          e.code == AppErrorCode.forbidden;

      if (isAuthIneligible) {
        // 401, 403, or ineligible role/status: best-effort sign-out, wipe token, and set unauthenticated
        await _bestEffortSignOut();
        await ref.read(tokenStorageProvider).clearToken();
        if (!ref.mounted) return;
        state = const SessionUnauthenticated();
      } else {
        // Network errors, timeouts, 5xx server errors: enter offline session if cached user exists
        final cachedUser = await ref
            .read(tokenStorageProvider)
            .getUserSnapshot();
        if (!ref.mounted) return;
        if (cachedUser != null) {
          state = SessionAuthenticated(cachedUser, isOfflineSession: true);
          unawaited(ref.read(syncEngineProvider.notifier).hydrateFromDb());
        } else {
          state = SessionBootError(e.message, error: e);
        }
      }
    } catch (e) {
      if (!ref.mounted) return;
      final cachedUser = await ref.read(tokenStorageProvider).getUserSnapshot();
      if (!ref.mounted) return;
      if (cachedUser != null) {
        state = SessionAuthenticated(cachedUser, isOfflineSession: true);
        unawaited(ref.read(syncEngineProvider.notifier).hydrateFromDb());
      } else {
        state = SessionBootError(e.toString(), error: e);
      }
    }
  }

  Future<void> _hydrateAndSyncOnline(SyncEngine engine) async {
    await engine.hydrateFromDb();
    if (!ref.mounted) return;
    if (ref.read(connectivityProvider).isEffectivelyOnline &&
        state is SessionAuthenticated) {
      await engine.syncNow();
    }
  }

  /// Re-verifies an offline session against `/api/v1/auth/me` when online.
  Future<void> reverifyOfflineSession() async {
    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      if (!ref.mounted) return;
      await ref.read(tokenStorageProvider).saveUserSnapshot(user);
      if (!ref.mounted) return;
      state = SessionAuthenticated(user, isOfflineSession: false);
      unawaited(ref.read(syncEngineProvider.notifier).hydrateFromDb());
    } on AppException catch (e) {
      if (!ref.mounted) return;
      final isAuthIneligible =
          e.statusCode == 401 ||
          e.statusCode == 403 ||
          e.code == AppErrorCode.unauthorized ||
          e.code == AppErrorCode.forbidden;

      if (isAuthIneligible) {
        // 401/403 pauses sync and prompts re-auth while preserving local DB & outbox.
        ref.read(syncPausedProvider.notifier).pause();
        ref.read(syncEngineProvider.notifier).cancelActiveSync();
        await ref.read(tokenStorageProvider).clearToken();
        if (!ref.mounted) return;
        state = const SessionUnauthenticated();
      }
      // Network errors leave the offline session active until next reconnect.
    } catch (_) {
      // Transient errors leave the offline session active.
    }
  }

  /// Mark the session as authenticated with active user details.
  void setAuthenticated(CurrentUser user) {
    _sessionEpoch++;
    ref.read(tokenStorageProvider).saveUserSnapshot(user);
    ref.read(syncPausedProvider.notifier).resume();
    state = SessionAuthenticated(user);
    final engine = ref.read(syncEngineProvider.notifier);
    if (ref.read(connectivityProvider).isEffectivelyOnline) {
      unawaited(_hydrateAndBootstrapOnline(engine));
    } else {
      unawaited(engine.hydrateFromDb());
    }
  }

  Future<void> _hydrateAndBootstrapOnline(SyncEngine engine) async {
    await engine.hydrateFromDb();
    if (!ref.mounted) return;
    if (ref.read(connectivityProvider).isEffectivelyOnline &&
        state is SessionAuthenticated) {
      await engine.triggerBootstrap();
    }
  }

  /// Mark the session as unauthenticated when logged out or session expires.
  void setUnauthenticated() {
    _sessionEpoch++;
    ref.read(syncPausedProvider.notifier).pause();
    ref.read(syncEngineProvider.notifier).cancelActiveSync();
    state = const SessionUnauthenticated();
  }

  /// Cancels in-flight sync, clears token storage and user snapshot, pauses
  /// sync, signs out best-effort, and marks session as unauthenticated.
  Future<void> logout() async {
    _sessionEpoch++;
    ref.read(syncPausedProvider.notifier).pause();
    await ref.read(syncEngineProvider.notifier).cancelAndAwaitSync();
    if (!ref.mounted) return;
    await _bestEffortSignOut();
    final tokenStorage = ref.read(tokenStorageProvider);
    await tokenStorage.clearToken();
    await tokenStorage.clearUserSnapshot();
    if (!ref.mounted) return;
    state = const SessionUnauthenticated();
  }

  /// Best-effort sign-out call to revoke server session on server before local wipe.
  Future<void> _bestEffortSignOut() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {
      // Best-effort ignore
    }
  }
}

/// Provider exposing the current global session status.
final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);

/// Tracks whether syncing is paused due to an expired/unauthorized session (`401`).
class SyncPausedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void pause() => state = true;

  void resume() => state = false;
}

/// Provider exposing whether background sync is currently paused awaiting re-auth.
final syncPausedProvider = NotifierProvider<SyncPausedNotifier, bool>(
  SyncPausedNotifier.new,
);

/// Convenience provider returning the currently authenticated user, or null.
final currentUserProvider = Provider<CurrentUser?>((ref) {
  final session = ref.watch(sessionProvider);
  return switch (session) {
    SessionAuthenticated(:final user) => user,
    _ => null,
  };
});
