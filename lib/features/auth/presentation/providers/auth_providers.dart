import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/database/outbox_guard_service.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/repositories/auth_repository.dart';

/// Holds a pending cross-user login conflict when another user has unsynced
/// records in `sync_outbox`.
class PendingCrossUserLogin {
  const PendingCrossUserLogin({required this.user, required this.conflict});

  final CurrentUser user;
  final OutboxGuardConflict conflict;
}

/// Notifier managing the login UI submission state (idle, loading, error).
class AuthNotifier extends Notifier<AsyncValue<void>> {
  PendingCrossUserLogin? _pendingConflict;

  /// Non-null when login succeeded but is blocked by another user's outbox.
  PendingCrossUserLogin? get pendingConflict => _pendingConflict;

  @override
  AsyncValue<void> build() {
    return const AsyncData(null);
  }

  /// Perform login with email and password.
  Future<bool> login({required String email, required String password}) async {
    state = const AsyncLoading();
    _pendingConflict = null;

    try {
      final response = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password);

      // Guard against disposed notifier after async network call
      if (!ref.mounted) return false;

      final conflict = await ref
          .read(outboxGuardServiceProvider)
          .checkCrossUserConflict(response.user.id);
      if (!ref.mounted) return false;

      if (conflict != null) {
        _pendingConflict = PendingCrossUserLogin(
          user: response.user,
          conflict: conflict,
        );
        state = const AsyncData(null);
        return false;
      }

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

  /// Discards the previous user's unsynced outbox and completes login.
  Future<void> confirmDiscardAndLogin() async {
    final pending = _pendingConflict;
    if (pending == null) return;
    _pendingConflict = null;

    await ref.read(outboxGuardServiceProvider).discardAndClearLocalData();
    if (!ref.mounted) return;
    ref.read(sessionProvider.notifier).setAuthenticated(pending.user);
  }

  /// Cancels the blocked cross-user login, clearing the new token while
  /// preserving the previous user's outbox.
  Future<void> cancelCrossUserLogin() async {
    _pendingConflict = null;
    await ref.read(tokenStorageProvider).clearToken();
  }
}

/// Provider exposing login form state to LoginPage.
final authNotifierProvider = NotifierProvider<AuthNotifier, AsyncValue<void>>(
  AuthNotifier.new,
);
