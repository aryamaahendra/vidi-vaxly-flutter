import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/repositories/auth_repository.dart';

/// Notifier managing the login UI submission state (idle, loading, error).
class AuthNotifier extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncData(null);
  }

  /// Perform login with email and password.
  Future<bool> login({required String email, required String password}) async {
    state = const AsyncLoading();

    try {
      final response = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);

      // Guard against disposed notifier after async network call
      if (!ref.mounted) return false;

      // Update global session state to authenticated
      ref.read(sessionProvider.notifier).setAuthenticated(response.user);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      if (!ref.mounted) return false;

      final appException = e is AppException ? e : AppException(e.toString());
      state = AsyncError(appException, st);
      return false;
    }
  }
}

/// Provider exposing login form state to LoginPage.
final authNotifierProvider = NotifierProvider<AuthNotifier, AsyncValue<void>>(
  AuthNotifier.new,
);
