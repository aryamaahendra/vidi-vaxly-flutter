import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_provider.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

/// Single API client wrapping Dio with centralized configuration and Better Auth single-token interceptor.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    Dio? dio,
    void Function()? onAuthFailed,
  }) : dio = dio ?? _createDefaultDio() {
    this.dio.interceptors.add(
      AuthInterceptor(tokenStorage: tokenStorage, onAuthFailed: onAuthFailed),
    );
  }

  /// Main Dio instance used by all repositories.
  final Dio dio;

  static Dio _createDefaultDio() {
    return Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
  }
}

/// Riverpod provider providing a single ApiClient instance.
final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(
    tokenStorage: tokenStorage,
    onAuthFailed: () {
      if (!ref.mounted) return;
      ref.read(sessionProvider.notifier).setUnauthenticated();
    },
  );
});
