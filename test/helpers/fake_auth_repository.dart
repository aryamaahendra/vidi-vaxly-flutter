import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/shared/models/auth_models.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';

import 'fake_token_storage.dart';

/// Test fake for AuthRepository providing controllable in-memory auth behavior.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    TokenStorage? tokenStorage,
    this.shouldFailLogin = false,
    this.errorMessage = 'Invalid email or password',
    this.currentUser = defaultUser,
    this.shouldFailStartup = false,
    this.startupException,
    this.apiClient,
  }) : tokenStorage = tokenStorage ?? FakeTokenStorage();
  static const defaultUser = CurrentUser(
    id: 'usr_test_staff',
    name: 'Test Staff',
    email: 'staff@vidi-vaxly.local',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Puskesmas Test',
        type: FacilityType.puskesmas,
      ),
    ],
  );

  @override
  final TokenStorage tokenStorage;

  @override
  final ApiClient? apiClient;
  final bool shouldFailLogin;
  final String errorMessage;
  CurrentUser currentUser;
  bool shouldFailStartup;
  AppException? startupException;
  int logoutCallCount = 0;
  @override
  Future<SignInResponse> login({
    required String email,
    required String password,
    bool persistToken = true,
  }) async {
    if (shouldFailLogin) {
      throw AppException(errorMessage);
    }

    if (currentUser.role == UserRole.guardian || !currentUser.isActive) {
      await tokenStorage.clearToken();
      throw const AppException(
        'Access restricted to active clinical staff and administrators.',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    const token = 'fake_better_auth_token_123';
    if (persistToken) {
      await tokenStorage.saveToken(token);
    }
    return SignInResponse(token: token, user: currentUser);
  }

  @override
  Future<CurrentUser> getCurrentUser() async {
    if (shouldFailStartup) {
      throw startupException ??
          const AppException(
            'No internet connection. Please check your network and try again.',
            code: AppErrorCode.networkError,
          );
    }

    final token = await tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      throw const AppException(
        'Unauthorized',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    if (currentUser.role == UserRole.guardian || !currentUser.isActive) {
      await tokenStorage.clearToken();
      throw const AppException(
        'Access restricted to active clinical staff and administrators.',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    return currentUser;
  }

  @override
  Future<void> logout() async {
    logoutCallCount++;
    await tokenStorage.clearToken();
  }

  @override
  Future<void> revokeSessionToken(String token) async {}

  @override
  Future<HealthResponse> getHealth() async {
    return HealthResponse(
      status: 'ok',
      timestamp: DateTime.now(),
      uptime: 100.0,
    );
  }
}
