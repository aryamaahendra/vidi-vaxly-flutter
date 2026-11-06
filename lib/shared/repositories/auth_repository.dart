import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/token_storage.dart';
import '../models/auth_models.dart';

/// Repository responsible for authentication data operations.
/// Follows the flow: screen -> provider -> repository -> API client.
///
/// AuthRepository is placed in shared/ per AGENTS.md Rule 3 & 4:
/// 'Features never import other features. Share via core/ or shared/.' and
/// 'Only app/ imports features/.' Both app-wide session management in core/ and
/// feature screens (auth, profile) consume AuthRepository.
class AuthRepository {
  AuthRepository({this.apiClient, required this.tokenStorage});

  final ApiClient? apiClient;

  ApiClient get _requireApiClient {
    final client = apiClient;
    if (client == null) {
      throw StateError(
        'ApiClient is required when performing network operations with AuthRepository.',
      );
    }
    return client;
  }

  final TokenStorage tokenStorage;

  /// Authenticate with email and password via `POST /api/auth/sign-in/email`
  /// and atomically hydrates user profile and assigned facilities via `GET /api/v1/auth/me`.
  ///
  /// Validates `user.status == ACTIVE` and `user.role` in `{STAFF, ADMIN}`.
  /// If hydration or eligibility fails for any reason during login, revokes session best-effort,
  /// wipes token storage, and throws [AppException].
  Future<SignInResponse> login({
    required String email,
    required String password,
  }) async {
    String? savedToken;
    try {
      final response = await _requireApiClient.dio.post<Map<String, dynamic>>(
        AppConfig.signInEmailEndpoint,
        data: SignInEmailRequest(email: email, password: password).toJson(),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException('Something went wrong. Please try again.');
      }

      final signInResponse = SignInResponse.fromJson(data);
      savedToken = signInResponse.token;
      await tokenStorage.saveToken(savedToken);

      // Immediately hydrate user profile and facility assignments via /me
      // login() tears down the session itself on any failure, so skip the
      // validator's own logout (avoids a duplicate sign-out call).
      final hydratedUser = await _fetchCurrentUser(revokeIfIneligible: false);
      return SignInResponse(token: savedToken, user: hydratedUser);
    } catch (e) {
      if (savedToken != null) {
        // Always roll back, even on a real HTTP 403 from /me.
        await _bestEffortSignOut(savedToken);
        await tokenStorage.clearToken();
      }
      if (e is AppException) rethrow;
      if (e is DioException) throw _mapDioException(e);
      throw const AppException('Something went wrong. Please try again.');
    }
  }

  /// Validates the current session via `GET /api/v1/auth/me`.
  ///
  /// Enforces `status == ACTIVE` and `role` in `{STAFF, ADMIN}`.
  Future<CurrentUser> getCurrentUser() =>
      _fetchCurrentUser(revokeIfIneligible: true);

  Future<CurrentUser> _fetchCurrentUser({
    required bool revokeIfIneligible,
  }) async {
    try {
      final response = await _requireApiClient.dio.get<Map<String, dynamic>>(
        AppConfig.authMeEndpoint,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException('Something went wrong. Please try again.');
      }

      final user = CurrentUser.fromJson(data);
      await _validateEligibleUser(user, revokeIfIneligible: revokeIfIneligible);

      return user;
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw const AppException('Something went wrong. Please try again.');
    }
  }

  /// Helper enforcing `user.isClinicalEligible` (`status == ACTIVE` and `role` in `{STAFF, ADMIN}`).
  /// If ineligible, revokes server session best-effort, clears local token, and throws 403 [AppException].
  Future<void> _validateEligibleUser(
    CurrentUser user, {
    required bool revokeIfIneligible,
  }) async {
    if (!user.isClinicalEligible) {
      if (revokeIfIneligible) await logout();
      throw const AppException(
        'Access restricted to active clinical staff and administrators.',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }
  }

  /// Log out by calling `POST /api/auth/sign-out` best-effort and clearing local token storage.
  Future<void> logout() async {
    await _bestEffortSignOut();
    await tokenStorage.clearToken();
  }

  /// Check server health via `GET /api/health`.
  Future<HealthResponse> getHealth() async {
    try {
      final response = await _requireApiClient.dio.get<Map<String, dynamic>>(
        AppConfig.healthEndpoint,
      );
      final data = response.data;
      if (data == null) {
        throw const AppException('Something went wrong. Please try again.');
      }
      return HealthResponse.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    } catch (e) {
      if (e is AppException) rethrow;
      throw const AppException('Something went wrong. Please try again.');
    }
  }

  /// Best-effort sign-out call to revoke server session without throwing on network failure.
  Future<void> _bestEffortSignOut([String? token]) async {
    try {
      final options = token != null
          ? Options(headers: {'Authorization': 'Bearer $token'})
          : null;
      await _requireApiClient.dio.post<dynamic>(
        AppConfig.signOutEndpoint,
        options: options,
      );
    } catch (_) {
      // Best effort ignore
    }
  }

  /// Translates low-level DioExceptions into structured AppExceptions.
  AppException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const AppException(
        'No internet connection. Please check your network and try again.',
        code: AppErrorCode.networkError,
      );
    }

    final statusCode = e.response?.statusCode;
    final data = e.response?.data;

    if (data is Map<String, dynamic>) {
      return AppException.fromApiV1Error(data, statusCode: statusCode);
    }

    if (statusCode == 401) {
      return const AppException(
        'Invalid email or password',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    if (statusCode == 403) {
      return const AppException(
        'Access denied',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return AppException(
        'Server error. Please try again later.',
        code: AppErrorCode.internalError,
        statusCode: statusCode,
      );
    }

    return AppException(
      'Something went wrong. Please try again.',
      statusCode: statusCode,
    );
  }
}

/// Simulated authentication repository used when [AppConfig.useMockAuth] is true.
class MockAuthRepository extends AuthRepository {
  MockAuthRepository({required super.tokenStorage}) : super(apiClient: null);

  static const CurrentUser mockStaffMelatiUser = CurrentUser(
    id: 'usr_staff_melati',
    name: 'Kader Melati',
    email: 'kader.melati@vidi-vaxly.local',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_posyandu_melati',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
        code: 'POS-001',
        wilayahId: 'wil_desa_bogor_1',
        wilayah: FacilityWilayahSummary(
          id: 'wil_desa_bogor_1',
          code: '32.71.01.1001',
          name: 'Pabaton',
          level: 'DESA_KELURAHAN',
        ),
      ),
    ],
  );

  static const _mockWilayahBogorTengah = FacilityWilayahSummary(
    id: 'wil_kec_bogor_tengah',
    code: '32.71.01',
    name: 'Kecamatan Bogor Tengah',
    level: 'KECAMATAN',
  );

  static const CurrentUser mockStaffGajahMadaUser = CurrentUser(
    id: 'usr_staff_gajahmada',
    name: 'Perawat Gajah Mada',
    email: 'perawat.gajahmada@vidi-vaxly.local',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_puskesmas_bogor',
        name: 'Puskesmas Bogor Tengah',
        type: FacilityType.puskesmas,
        code: 'PUSK-001',
        wilayahId: 'wil_kec_bogor_tengah',
        wilayah: _mockWilayahBogorTengah,
      ),
    ],
  );

  static const CurrentUser mockAdminUser = CurrentUser(
    id: 'usr_admin_super',
    name: 'Super Admin',
    email: 'super@admin.com',
    role: UserRole.admin,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_puskesmas_bogor',
        name: 'Puskesmas Bogor Tengah',
        type: FacilityType.puskesmas,
        code: 'PUSK-001',
        wilayahId: 'wil_kec_bogor_tengah',
        wilayah: _mockWilayahBogorTengah,
      ),
    ],
  );

  /// Backwards-compatibility alias for [mockStaffMelatiUser].
  static const CurrentUser mockStaffUser = mockStaffMelatiUser;

  @override
  Future<SignInResponse> login({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.contains('guardian')) {
      throw const AppException(
        'Access restricted to active clinical staff and administrators.',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    if (normalizedEmail.contains('inactive')) {
      throw const AppException(
        'Access restricted to active clinical staff and administrators.',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    if (password != 'password123') {
      throw const AppException(
        'Wrong email or password',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    final CurrentUser user;
    if (normalizedEmail == 'super@admin.com' ||
        normalizedEmail.contains('admin')) {
      user = mockAdminUser;
    } else if (normalizedEmail == 'perawat.gajahmada@vidi-vaxly.local') {
      user = mockStaffGajahMadaUser;
    } else {
      user = mockStaffMelatiUser;
    }

    const token = 'mock_better_auth_session_token_xyz';

    await tokenStorage.saveToken(token);
    return SignInResponse(token: token, user: user);
  }

  @override
  Future<CurrentUser> getCurrentUser() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final token = await tokenStorage.getToken();
    if (token == null || token.isEmpty) {
      throw const AppException(
        'Unauthorized',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }
    return mockStaffUser;
  }

  @override
  Future<void> logout() async {
    await tokenStorage.clearToken();
  }

  @override
  Future<HealthResponse> getHealth() async {
    return HealthResponse(
      status: 'ok',
      timestamp: DateTime.now(),
      uptime: 42.0,
    );
  }
}

/// Riverpod provider for AuthRepository.
/// Returns [MockAuthRepository] when [AppConfig.useMockAuth] is true.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  if (AppConfig.useMockAuth) {
    return MockAuthRepository(tokenStorage: tokenStorage);
  }
  final apiClient = ref.watch(apiClientProvider);
  return AuthRepository(apiClient: apiClient, tokenStorage: tokenStorage);
});
