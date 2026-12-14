import '../../../core/errors/app_exception.dart';
import '../../models/auth_models.dart';
import '../auth_repository.dart';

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
    bool persistToken = true,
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

    if (persistToken) {
      await tokenStorage.saveToken(token);
    }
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
  Future<void> revokeSessionToken(String token) async {}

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
