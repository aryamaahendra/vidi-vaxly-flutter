import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import 'models/token_response.dart';

/// Repository responsible for authentication data operations.
/// Follows the rule: UI calls providers -> providers call repositories -> repositories call ApiClient.
class AuthRepository {
  AuthRepository({required this.apiClient, required this.tokenStorage});

  final ApiClient apiClient;
  final TokenStorage tokenStorage;

  /// Authenticate with email and password.
  /// If `AppConfig.useMockAuth` is true, simulates a login with fake tokens.
  Future<TokenResponse> login({
    required String email,
    required String password,
  }) async {
    if (AppConfig.useMockAuth) {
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

    try {
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        AppConfig.loginEndpoint,
        data: {'email': email, 'password': password},
      );

      final tokenResponse = TokenResponse.fromJson(response.data!);
      await tokenStorage.saveTokens(
        accessToken: tokenResponse.accessToken,
        refreshToken: tokenResponse.refreshToken,
      );

      return tokenResponse;
    } on DioException catch (e) {
      final data = e.response?.data;
      String? message;
      if (data is Map && data['message'] != null) {
        message = data['message'].toString();
      }
      throw Exception(
        message ?? e.message ?? 'Login failed. Please check your credentials.',
      );
    }
  }

  /// Request a new access token using the stored refresh token.
  Future<TokenResponse?> refresh() async {
    final currentRefreshToken = await tokenStorage.getRefreshToken();
    if (currentRefreshToken == null || currentRefreshToken.isEmpty) {
      await logout();
      return null;
    }

    if (AppConfig.useMockAuth) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      const mockRefreshed = TokenResponse(
        accessToken: 'mock_access_token_refreshed',
        refreshToken: 'mock_refresh_token_456',
      );
      await tokenStorage.saveTokens(
        accessToken: mockRefreshed.accessToken,
        refreshToken: mockRefreshed.refreshToken,
      );
      return mockRefreshed;
    }

    try {
      final response = await apiClient.dio.post<Map<String, dynamic>>(
        AppConfig.refreshEndpoint,
        data: {'refresh_token': currentRefreshToken},
      );

      final tokenResponse = TokenResponse.fromJson(response.data!);
      await tokenStorage.saveTokens(
        accessToken: tokenResponse.accessToken,
        refreshToken: tokenResponse.refreshToken.isNotEmpty
            ? tokenResponse.refreshToken
            : currentRefreshToken,
      );

      return tokenResponse;
    } catch (_) {
      await logout();
      return null;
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
}

/// Riverpod provider for AuthRepository.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    apiClient: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(tokenStorageProvider),
  );
});
