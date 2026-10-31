import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';

/// The high-level authentication statuses for the app.
enum AuthStatus { loading, authenticated, unauthenticated }

/// Represents the current state of authentication in the app.
class AuthState {
  const AuthState({required this.status, this.errorMessage});

  final AuthStatus status;
  final String? errorMessage;

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isUnauthenticated => status == AuthStatus.unauthenticated;

  AuthState copyWith({
    AuthStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Riverpod Notifier managing authentication state transitions.
class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    // When a 401 refresh fails in Dio interceptor, transition the user to logged out
    final apiClient = ref.watch(apiClientProvider);
    apiClient.onAuthFailed = handleSessionExpired;

    // Check secure storage for an existing session on app startup
    _checkInitialSession();

    return const AuthState(status: AuthStatus.loading);
  }

  Future<void> _checkInitialSession() async {
    final hasSession = await ref.read(authRepositoryProvider).hasSession();
    state = AuthState(
      status: hasSession
          ? AuthStatus.authenticated
          : AuthStatus.unauthenticated,
    );
  }

  /// Perform login with email and password. Returns true on success.
  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.loading, clearError: true);

    try {
      await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);
      state = const AuthState(status: AuthStatus.authenticated);
      return true;
    } catch (e) {
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  /// Perform logout by clearing storage and resetting state to unauthenticated.
  Future<void> logout() async {
    state = const AuthState(status: AuthStatus.loading);
    await ref.read(authRepositoryProvider).logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Called automatically when a session expires and refresh fails.
  void handleSessionExpired() {
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Your session has expired. Please sign in again.',
    );
  }
}

/// Provider exposing the auth state and operations.
final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
