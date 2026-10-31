import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import '../../features/auth/data/models/token_response.dart';

/// Interceptor that attaches the Bearer token to outgoing HTTP requests
/// and handles token refreshing when receiving a 401 Unauthorized response.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor({
    required this.dio,
    required this.tokenStorage,
    this.onAuthFailed,
  });

  final Dio dio;
  final TokenStorage tokenStorage;

  /// Optional callback invoked when authentication completely fails
  /// (e.g. refresh token expired) so the app can update the auth state.
  final void Function()? onAuthFailed;

  static const String _retryKey = 'is_retry';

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

    final alreadyRetried = err.requestOptions.extra[_retryKey] == true;

    // Avoid infinite refresh loops: if 401 came from auth endpoint or already retried
    if (isAuthEndpoint || alreadyRetried) {
      await tokenStorage.clearTokens();
      onAuthFailed?.call();
      return handler.next(err);
    }

    // Mark that this request is being retried once
    err.requestOptions.extra[_retryKey] = true;

    final refreshToken = await tokenStorage.getRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      await tokenStorage.clearTokens();
      onAuthFailed?.call();
      return handler.next(err);
    }

    try {
      String newAccessToken;

      if (AppConfig.useMockAuth) {
        // Mock refresh for local development without backend
        newAccessToken = 'mock_access_token_refreshed';
        await tokenStorage.saveTokens(
          accessToken: newAccessToken,
          refreshToken: refreshToken,
        );
      } else {
        // Create an isolated Dio instance to avoid recursive interceptor calls
        final refreshDio = Dio(
          BaseOptions(
            baseUrl: AppConfig.apiBaseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
          ),
        );

        final response = await refreshDio.post<Map<String, dynamic>>(
          AppConfig.refreshEndpoint,
          data: {'refresh_token': refreshToken},
        );

        final tokenResponse = TokenResponse.fromJson(response.data!);
        newAccessToken = tokenResponse.accessToken;

        await tokenStorage.saveTokens(
          accessToken: tokenResponse.accessToken,
          refreshToken: tokenResponse.refreshToken.isNotEmpty
              ? tokenResponse.refreshToken
              : refreshToken,
        );
      }

      // Retry original request with the fresh access token
      final options = err.requestOptions;
      options.headers['Authorization'] = 'Bearer $newAccessToken';

      final retryResponse = await dio.fetch(options);
      return handler.resolve(retryResponse);
    } catch (refreshError) {
      // Refresh failed: session is dead, clear tokens and notify
      await tokenStorage.clearTokens();
      onAuthFailed?.call();
      return handler.next(err);
    }
  }
}
