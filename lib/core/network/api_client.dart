import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_provider.dart';
import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'auth_interceptor.dart';

/// Single API client wrapping Dio with centralized configuration and interceptors.
///
/// Holds two Dio instances:
/// - [dio]: The main instance with [AuthInterceptor] for all app requests.
/// - [refreshDio]: A plain instance without interceptors used solely for token refresh
///   to avoid recursive 401 refresh loops.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    Dio? dio,
    Dio? refreshDio,
    void Function()? onAuthFailed,
  }) : dio = dio ?? _createDefaultDio(),
       refreshDio = refreshDio ?? _createRefreshDio() {
    this.dio.interceptors.add(
      AuthInterceptor(
        dio: this.dio,
        refreshDio: this.refreshDio,
        tokenStorage: tokenStorage,
        onAuthFailed: onAuthFailed,
      ),
    );
  }

  /// Main Dio instance used by repositories.
  final Dio dio;

  /// Plain Dio instance used exclusively for refresh calls without interceptors.
  final Dio refreshDio;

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

  static Dio _createRefreshDio() {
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
      ref.read(sessionProvider.notifier).setUnauthenticated();
    },
  );
});
