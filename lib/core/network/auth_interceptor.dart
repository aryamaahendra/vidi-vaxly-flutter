import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// Interceptor that attaches the single Better Auth Bearer token to outgoing HTTP requests
/// and handles 401 Unauthorized responses by clearing local storage and notifying the session.
///
/// Deduplicates concurrent 401 errors so token wipe and auth-failed callbacks only run once.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.tokenStorage, this.onAuthFailed});

  final TokenStorage tokenStorage;

  /// Callback invoked when a 401 response occurs, transitioning session state to unauthenticated.
  final void Function()? onAuthFailed;

  /// Tracks active token wipe Future to deduplicate concurrent 401 handlers.
  Future<void>? _activeWipe;

  bool _isAuthEndpoint(String path) {
    final uri = Uri.tryParse(path);
    final normalizedPath = uri != null && uri.path.isNotEmpty ? uri.path : path;
    return normalizedPath == AppConfig.signInEmailEndpoint ||
        normalizedPath == AppConfig.signOutEndpoint ||
        normalizedPath.endsWith(AppConfig.signInEmailEndpoint) ||
        normalizedPath.endsWith(AppConfig.signOutEndpoint);
  }

  bool _isSignInEndpoint(String path) {
    final uri = Uri.tryParse(path);
    final normalizedPath = uri != null && uri.path.isNotEmpty ? uri.path : path;
    return normalizedPath == AppConfig.signInEmailEndpoint ||
        normalizedPath.endsWith(AppConfig.signInEmailEndpoint);
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Exclude sign-in endpoint from Authorization header injection
    final isSignInEndpoint = _isSignInEndpoint(options.path);

    if (!isSignInEndpoint && !options.headers.containsKey('Authorization')) {
      final token = await tokenStorage.getToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    if (statusCode != 401) {
      return handler.next(err);
    }

    // Never wipe token or trigger callback if 401 came from sign-in or sign-out endpoints
    final path = err.requestOptions.path;
    final isAuthEndpoint = _isAuthEndpoint(path);

    if (isAuthEndpoint) {
      return handler.next(err);
    }

    // Deduplicate concurrent 401 clearing
    await _handleAuthFailure();

    return handler.next(err);
  }

  Future<void> _handleAuthFailure() {
    final active = _activeWipe;
    if (active != null) {
      return active;
    }

    final completer = Completer<void>();
    _activeWipe = completer.future;

    () async {
      try {
        await tokenStorage.clearToken();
        onAuthFailed?.call();
      } finally {
        completer.complete();
        await Future<void>.delayed(Duration.zero);
        _activeWipe = null;
      }
    }();

    return completer.future;
  }
}
