import 'package:my_app/core/auth/models/token_response.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/auth/data/auth_repository.dart';

import 'fake_token_storage.dart';

/// Test fake for AuthRepository providing controllable in-memory auth behavior.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    TokenStorage? tokenStorage,
    this.shouldFailLogin = false,
    this.errorMessage = 'Wrong email or password',
  }) : tokenStorage = tokenStorage ?? FakeTokenStorage(),
       apiClient = ApiClient(tokenStorage: tokenStorage ?? FakeTokenStorage());

  @override
  final TokenStorage tokenStorage;

  @override
  final ApiClient apiClient;

  final bool shouldFailLogin;
  final String errorMessage;

  @override
  Future<TokenResponse> login({
    required String email,
    required String password,
  }) async {
    if (shouldFailLogin) {
      throw AppException(errorMessage);
    }

    const response = TokenResponse(
      accessToken: 'fake_access_token',
      refreshToken: 'fake_refresh_token',
    );

    await tokenStorage.saveTokens(
      accessToken: response.accessToken,
      refreshToken: response.refreshToken,
    );

    return response;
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
