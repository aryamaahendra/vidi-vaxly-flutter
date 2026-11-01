import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/models/user.dart';
import '../errors/app_exception.dart';
import '../storage/token_storage.dart';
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

/// User has an active, valid session verified against `/api/v1/auth/me`.
final class SessionAuthenticated extends SessionState {
  const SessionAuthenticated(this.user);

  final CurrentUser user;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionAuthenticated && other.user.id == user.id);

  @override
  int get hashCode => Object.hash(runtimeType, user.id);
}

/// Transient network error during cold-start startup validation.
///
/// Preserves stored token so user can retry or sign out.
final class SessionBootError extends SessionState {
  const SessionBootError(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionBootError && other.message == message);

  @override
  int get hashCode => Object.hash(runtimeType, message);
}

/// Manages application-wide session status read by router, home, and profile.
///
/// Written by login, logout, startup check, and token expiration handlers.
class SessionNotifier extends Notifier<SessionState> {
  Future<void>? _initFuture;

  /// Exposed future for testing and awaiting startup initialization.
  Future<void>? get initFuture => _initFuture;

  @override
  SessionState build() {
    _initFuture = _initSession();
    return const SessionUnknown();
  }

  Future<void> _initSession() async {
    final tokenStorage = ref.read(tokenStorageProvider);
    final hasToken = await tokenStorage.hasToken();

    if (!ref.mounted) return;

    if (!hasToken) {
      state = const SessionUnauthenticated();
      return;
    }

    await retryStartupCheck();
  }

  /// Retries cold-start session validation against `/api/v1/auth/me`.
  Future<void> retryStartupCheck() async {
    state = const SessionUnknown();

    try {
      final user = await ref.read(authRepositoryProvider).getCurrentUser();
      if (!ref.mounted) return;
      state = SessionAuthenticated(user);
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
        // Network errors, timeouts, 5xx server errors, or unexpected failures: preserve token
        state = SessionBootError(e.message);
      }
    } catch (e) {
      if (!ref.mounted) return;
      // Other unexpected client/runtime errors on startup: preserve token and treat as boot error
      state = SessionBootError(e.toString());
    }
  }

  /// Mark the session as authenticated with active user details.
  void setAuthenticated(CurrentUser user) {
    state = SessionAuthenticated(user);
  }

  /// Mark the session as unauthenticated when logged out or session expires.
  void setUnauthenticated() {
    state = const SessionUnauthenticated();
  }

  /// Clears token storage, signs out best-effort, and marks session as unauthenticated.
  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {
      // Best-effort logout ignore
    }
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

/// Convenience provider returning the currently authenticated user, or null.
final currentUserProvider = Provider<CurrentUser?>((ref) {
  final session = ref.watch(sessionProvider);
  return switch (session) {
    SessionAuthenticated(:final user) => user,
    _ => null,
  };
});
