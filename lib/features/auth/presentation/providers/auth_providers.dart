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
  const PendingCrossUserLogin({
    required this.user,
    required this.token,
    required this.conflict,
  });

  final CurrentUser user;
  final String token;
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
      // Do not persist the new user's token until cross-user outbox/DB checks pass.
      final response = await ref
          .read(authRepositoryProvider)
          .login(email: email, password: password, persistToken: false);

      // Guard against disposed notifier after async network call
      if (!ref.mounted) return false;

      final guard = ref.read(outboxGuardServiceProvider);
      final previousUserId = await guard.getLastOwnerUserId();
      if (!ref.mounted) return false;

      if (previousUserId != null && previousUserId != response.user.id) {
        final pendingCount = await guard.getPendingOutboxCount();
        if (!ref.mounted) return false;

        if (pendingCount > 0) {
          _pendingConflict = PendingCrossUserLogin(
            user: response.user,
            token: response.token,
            conflict: OutboxGuardConflict(
              pendingCount: pendingCount,
              ownerUserId: previousUserId,
            ),
          );
          state = const AsyncData(null);
          return false;
        }

        // Different user with empty outbox: silently wipe previous user's
        // cached clinical PII before persisting the new user's token.
        await guard.discardAndClearLocalData();
        if (!ref.mounted) return false;
      }

      await ref.read(tokenStorageProvider).saveToken(response.token);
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

  /// Discards the previous user's unsynced outbox and completes login.
  Future<void> confirmDiscardAndLogin() async {
    final pending = _pendingConflict;
    if (pending == null) return;
    _pendingConflict = null;
    state = const AsyncLoading();

    try {
      await ref.read(outboxGuardServiceProvider).discardAndClearLocalData();
      if (!ref.mounted) return;
      await ref.read(tokenStorageProvider).saveToken(pending.token);
      if (!ref.mounted) return;
      ref.read(sessionProvider.notifier).setAuthenticated(pending.user);
      state = const AsyncData(null);
    } catch (e, st) {
      if (!ref.mounted) return;
      final appException = e is AppException ? e : AppException(e.toString());
      state = AsyncError(appException, st);
    }
  }

  /// Cancels the blocked cross-user login, revoking the in-memory token
  /// best-effort while preserving the previous user's local outbox.
  Future<void> cancelCrossUserLogin() async {
    final pending = _pendingConflict;
    _pendingConflict = null;
    if (pending != null) {
      await ref.read(authRepositoryProvider).revokeSessionToken(pending.token);
    }
  }
}

/// Provider exposing login form state to LoginPage.
final authNotifierProvider = NotifierProvider<AuthNotifier, AsyncValue<void>>(
  AuthNotifier.new,
);
