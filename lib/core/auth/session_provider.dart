import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_storage.dart';

/// The authentication session status of the application.
enum SessionStatus {
  /// App is reading stored credentials on cold start.
  unknown,

  /// User is authenticated with a valid stored session.
  authenticated,

  /// User has no active session or session has expired.
  unauthenticated,
}

/// Manages application-wide session status read by router, home, and profile.
///
/// Written by login, logout, and token expiration handlers.
class SessionNotifier extends Notifier<SessionStatus> {
  @override
  SessionStatus build() {
    // Check persistent token storage on startup
    _initSession();
    return SessionStatus.unknown;
  }

  Future<void> _initSession() async {
    final hasToken = await ref.read(tokenStorageProvider).hasAccessToken();
    // Guard against notifier being disposed while reading storage
    if (!ref.mounted) return;

    state = hasToken
        ? SessionStatus.authenticated
        : SessionStatus.unauthenticated;
  }

  /// Mark the session as authenticated after successful login.
  void setAuthenticated() {
    state = SessionStatus.authenticated;
  }

  /// Mark the session as unauthenticated when logged out or session expires.
  void setUnauthenticated() {
    state = SessionStatus.unauthenticated;
  }

  /// Convenience method to clear tokens and mark session as unauthenticated.
  Future<void> logout() async {
    await ref.read(tokenStorageProvider).clearTokens();
    if (!ref.mounted) return;
    state = SessionStatus.unauthenticated;
  }
}

/// Provider exposing the current global session status.
final sessionProvider = NotifierProvider<SessionNotifier, SessionStatus>(
  SessionNotifier.new,
);
