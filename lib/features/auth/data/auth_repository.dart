import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/models/token_response.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

/// Repository responsible for authentication data operations.
/// Follows the flow: screen -> provider -> repository -> API client.
class AuthRepository {
  AuthRepository({required this.apiClient, required this.tokenStorage});

  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  /// Authenticate with email and password using the real backend API.
  Future<TokenResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        AppConfig.loginEndpoint,
        data: {'email': email, 'password': password},
      );

      final data = response.data;
      if (data == null) {
        throw const AppException('Something went wrong. Please try again.');
      }

      final tokenResponse = TokenResponse.fromJson(data);
      await tokenStorage.saveTokens(
        accessToken: tokenResponse.accessToken,
        refreshToken: tokenResponse.refreshToken,
      );

      return tokenResponse;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw const AppException('Something went wrong. Please try again.');
    }
  }

  /// Log out by clearing stored credentials.
  Future<void> logout() async {
    await tokenStorage.clearTokens();
  }

  /// Check if the user has an existing session on app startup.
  Future<bool> hasSession() async {
    return tokenStorage.hasAccessToken();
  }

  /// Translates low-level DioExceptions into user-friendly AppExceptions.
  AppException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const AppException('No internet connection');
    }

    final statusCode = e.response?.statusCode;
    if (statusCode == 401 || statusCode == 403) {
      return const AppException('Wrong email or password');
    }

    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return AppException(data['message'].toString());
    }

    return const AppException('Something went wrong. Please try again.');
  }
}

/// Simulated authentication repository used when [AppConfig.useMockAuth] is true.
class MockAuthRepository extends AuthRepository {
  MockAuthRepository({required super.tokenStorage})
    : super(apiClient: ApiClient(tokenStorage: tokenStorage));

  @override
  Future<TokenResponse> login({
    required String email,
    required String password,
  }) async {
    // Simulate network latency for mock development
    await Future<void>.delayed(const Duration(milliseconds: 600));

    const mockResponse = TokenResponse(
      accessToken: 'mock_access_token_123',
      refreshToken: 'mock_refresh_token_456',
    );

    await tokenStorage.saveTokens(
      accessToken: mockResponse.accessToken,
      refreshToken: mockResponse.refreshToken,
    );

    return mockResponse;
  }

  @override
  Future<void> logout() async {
    await tokenStorage.clearTokens();
  }

  @override
  Future<bool> hasSession() async {
    return tokenStorage.hasAccessToken();
  }
}

/// Riverpod provider for AuthRepository.
/// Returns [MockAuthRepository] when [AppConfig.useMockAuth] is true.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  if (AppConfig.useMockAuth) {
    return MockAuthRepository(tokenStorage: tokenStorage);
  }
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    tokenStorage: tokenStorage,
  );
});
