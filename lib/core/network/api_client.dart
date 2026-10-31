import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

/// Single API client wrapping Dio with centralized configuration and interceptors.
class ApiClient {
  ApiClient({required TokenStorage tokenStorage, Dio? dio})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: AppConfig.apiBaseUrl,
              connectTimeout: AppConfig.connectTimeout,
              receiveTimeout: AppConfig.receiveTimeout,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
              },
            ),
          ) {
    this.dio.interceptors.add(
      AuthInterceptor(
        dio: this.dio,
        tokenStorage: tokenStorage,
        onAuthFailed: () => onAuthFailed?.call(),
      ),
    );
  }

  final Dio dio;

  /// Callback called by the AuthInterceptor when token refresh fails.
  void Function()? onAuthFailed;
}

/// Riverpod provider providing a single ApiClient instance.
final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(tokenStorage: tokenStorage);
});
