import 'package:dio/dio.dart';

import '../auth/models/token_response.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';

/// Interceptor that attaches the Bearer token to outgoing HTTP requests
/// and handles token refreshing when receiving a 401 Unauthorized response.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.dio,
    required this.refreshDio,
    required this.tokenStorage,
    this.onAuthFailed,
  });

  /// Main Dio instance used to retry requests.
  final Dio dio;

  /// Plain Dio instance without interceptors used solely for refresh requests.
  final Dio refreshDio;

  final TokenStorage tokenStorage;

  /// Callback invoked when authentication completely fails
  /// (e.g. refresh token expired or invalid) so the app can update session state.
  final void Function()? onAuthFailed;

  /// Single in-flight refresh Future shared across concurrent 401s.
  Future<String?>? _inFlightRefresh;

  static const String _retriedKey = 'retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip attaching authorization header for login and refresh endpoints
    final isAuthEndpoint =
        options.path.contains(AppConfig.loginEndpoint) ||
        options.path.contains(AppConfig.refreshEndpoint);

    if (!isAuthEndpoint && !options.headers.containsKey('Authorization')) {
      final token = await tokenStorage.getAccessToken();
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
    // Only attempt refresh on 401 Unauthorized errors
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    final isAuthEndpoint =
        err.requestOptions.path.contains(AppConfig.loginEndpoint) ||
        err.requestOptions.path.contains(AppConfig.refreshEndpoint);

    final alreadyRetried = err.requestOptions.extra[_retriedKey] == true;

    // Never refresh if 401 came from auth endpoint or has already been retried once
    if (isAuthEndpoint || alreadyRetried) {
      if (err.requestOptions.path.contains(AppConfig.refreshEndpoint)) {
        await _clearAndNotify();
      }
      return handler.next(err);
    }

    // Mark that this request is being retried once
    err.requestOptions.extra[_retriedKey] = true;

    try {
      final currentStoredToken = await tokenStorage.getAccessToken();
      final requestAuthHeader =
          err.requestOptions.headers['Authorization'] as String?;
      final requestToken = requestAuthHeader?.replaceFirst('Bearer ', '');

      String? newAccessToken;
      if (currentStoredToken != null &&
          currentStoredToken.isNotEmpty &&
          currentStoredToken != requestToken) {
        // Token was already refreshed by another concurrent request
        newAccessToken = currentStoredToken;
      } else {
        newAccessToken = await _performRefresh();
      }

      if (newAccessToken == null || newAccessToken.isEmpty) {
        await _clearAndNotify();
        return handler.next(err);
      }

      // Retry original request with the fresh access token
      final options = err.requestOptions;
      options.headers['Authorization'] = 'Bearer $newAccessToken';

      final retryResponse = await dio.fetch(options);
      return handler.resolve(retryResponse);
    } catch (_) {
      await _clearAndNotify();
      return handler.next(err);
    }
  }

  Future<void> _clearAndNotify() async {
    await tokenStorage.clearTokens();
    onAuthFailed?.call();
  }

  /// Manages concurrent 401s by sharing one in-flight refresh future.
  Future<String?> _performRefresh() {
    if (_inFlightRefresh != null) {
      return _inFlightRefresh!;
    }

    final refreshFuture = _executeRefresh();
    _inFlightRefresh = refreshFuture;

    return refreshFuture.whenComplete(() {
      _inFlightRefresh = null;
    });
  }

  Future<String?> _executeRefresh() async {
    final refreshToken = await tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    try {
      final response = await refreshDio.post<Map<String, dynamic>>(
        AppConfig.refreshEndpoint,
        data: {'refresh_token': refreshToken},
      );

      final data = response.data;
      if (data == null) return null;

      final tokenResponse = TokenResponse.fromJson(data);
      final newAccessToken = tokenResponse.accessToken;
      if (newAccessToken.isEmpty) return null;

      await tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: tokenResponse.refreshToken.isNotEmpty
            ? tokenResponse.refreshToken
            : refreshToken,
      );

      return newAccessToken;
    } catch (_) {
      return null;
    }
  }
}
