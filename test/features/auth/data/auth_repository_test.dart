import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/models/user.dart';

import '../../../core/network/auth_interceptor_test.dart';
import '../../../helpers/fake_token_storage.dart';

void main() {
  late FakeTokenStorage tokenStorage;
  late Dio dio;
  late ApiClient apiClient;
  late AuthRepository authRepository;

  setUp(() {
    tokenStorage = FakeTokenStorage();
    dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    apiClient = ApiClient(tokenStorage: tokenStorage, dio: dio);
    authRepository = AuthRepository(
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    );
  });

  group('AuthRepository.login', () {
    test('Successful login with ACTIVE STAFF persists token', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'token': 'session_token_abc',
          'user': {
            'id': 'usr_1',
            'name': 'Bidan Lina',
            'email': 'lina@posyandu.id',
            'role': 'STAFF',
            'status': 'ACTIVE',
            'facilities': [
              {
                'id': 'fac_1',
                'name': 'Posyandu Melati',
                'type': 'POSYANDU',
                'address': 'Jl. Kenanga',
                'code': 'POS-01',
                'active': true,
                'createdAt': '2026-01-01T00:00:00Z',
                'updatedAt': '2026-01-01T00:00:00Z',
              },
            ],
          },
        }, 200);
      });

      final result = await authRepository.login(
        email: 'lina@posyandu.id',
        password: 'password123',
      );

      expect(result.token, 'session_token_abc');
      expect(result.user.name, 'Bidan Lina');
      expect(result.user.role, UserRole.staff);
      expect(await tokenStorage.getToken(), 'session_token_abc');
    });

    test(
      'Rejects GUARDIAN role with 403 AppException and clears token',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          if (options.path == AppConfig.signOutEndpoint) {
            return jsonResponse({'status': 'revoked'}, 200);
          }
          return jsonResponse({
            'token': 'guardian_token',
            'user': {
              'id': 'usr_guardian',
              'name': 'Ibu Ani',
              'email': 'ani@guardian.id',
              'role': 'GUARDIAN',
              'status': 'ACTIVE',
              'facilities': [],
            },
          }, 200);
        });

        expect(
          () => authRepository.login(
            email: 'ani@guardian.id',
            password: 'password123',
          ),
          throwsA(
            isA<AppException>()
                .having((e) => e.code, 'code', AppErrorCode.forbidden)
                .having((e) => e.statusCode, 'statusCode', 403),
          ),
        );

        expect(await tokenStorage.hasToken(), isFalse);
      },
    );

    test('Rejects INACTIVE user status with 403 AppException', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        if (options.path == AppConfig.signOutEndpoint) {
          return jsonResponse({'status': 'revoked'}, 200);
        }
        return jsonResponse({
          'token': 'inactive_token',
          'user': {
            'id': 'usr_inactive',
            'name': 'Inactive Staff',
            'email': 'staff@inactive.id',
            'role': 'STAFF',
            'status': 'INACTIVE',
            'facilities': [],
          },
        }, 200);
      });

      expect(
        () => authRepository.login(
          email: 'staff@inactive.id',
          password: 'password123',
        ),
        throwsA(
          isA<AppException>()
              .having((e) => e.code, 'code', AppErrorCode.forbidden)
              .having((e) => e.statusCode, 'statusCode', 403),
        ),
      );

      expect(await tokenStorage.hasToken(), isFalse);
    });

    test('Translates 401 ApiV1Error into structured AppException', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {
            'code': 'UNAUTHORIZED',
            'message': 'Invalid email or password',
          },
        }, 401);
      });

      expect(
        () => authRepository.login(email: 'wrong@test.com', password: 'wrong'),
        throwsA(
          isA<AppException>()
              .having((e) => e.code, 'code', AppErrorCode.unauthorized)
              .having((e) => e.message, 'message', 'Invalid email or password'),
        ),
      );
    });
  });

  group('AuthRepository.getCurrentUser', () {
    test('Returns CurrentUser when active staff token valid', () async {
      await tokenStorage.saveToken('valid_token');

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'id': 'usr_admin',
          'name': 'Super Admin',
          'email': 'admin@vaxly.id',
          'role': 'ADMIN',
          'status': 'ACTIVE',
          'facilities': [],
        }, 200);
      });

      final user = await authRepository.getCurrentUser();
      expect(user.id, 'usr_admin');
      expect(user.role, UserRole.admin);
      expect(user.status, UserStatus.active);
    });

    test('Rejects suspended user on cold-start validation', () async {
      await tokenStorage.saveToken('suspended_token');

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        if (options.path == AppConfig.signOutEndpoint) {
          return jsonResponse({'status': 'revoked'}, 200);
        }
        return jsonResponse({
          'id': 'usr_suspended',
          'name': 'Suspended Staff',
          'email': 'suspended@vaxly.id',
          'role': 'STAFF',
          'status': 'SUSPENDED',
          'facilities': [],
        }, 200);
      });

      try {
        await authRepository.getCurrentUser();
        fail('Should throw AppException');
      } on AppException catch (e) {
        expect(e.code, AppErrorCode.forbidden);
      }
      expect(await tokenStorage.hasToken(), isFalse);
    });
  });

  test('Captures status code on badResponse even with empty body', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return ResponseBody.fromString('', 502);
    });

    try {
      await authRepository.getCurrentUser();
      fail('Should throw AppException');
    } on AppException catch (e) {
      expect(e.statusCode, 502);
      expect(e.code, AppErrorCode.internalError);
    }
  });

  test('Captures 404 status code on badResponse with empty body', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return ResponseBody.fromString('', 404);
    });

    try {
      await authRepository.getCurrentUser();
      fail('Should throw AppException');
    } on AppException catch (e) {
      expect(e.statusCode, 404);
      expect(e.message, 'Something went wrong. Please try again.');
    }
  });

  group('AuthRepository.getHealth', () {
    test('Parses /api/health response successfully', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'status': 'ok',
          'timestamp': '2026-11-01T12:00:00.000Z',
          'uptime': 123.45,
        }, 200);
      });

      final health = await authRepository.getHealth();
      expect(health.status, 'ok');
      expect(health.uptime, 123.45);
    });
  });

  group('MockAuthRepository', () {
    late FakeTokenStorage mockTokenStorage;
    late MockAuthRepository mockRepo;

    setUp(() {
      mockTokenStorage = FakeTokenStorage();
      mockRepo = MockAuthRepository(tokenStorage: mockTokenStorage);
    });

    test('Does not instantiate ApiClient', () {
      expect(mockRepo.apiClient, isNull);
    });

    test(
      'Allows login with seeded staff kader.melati and password123',
      () async {
        final res = await mockRepo.login(
          email: 'kader.melati@vidi-vaxly.local',
          password: 'password123',
        );
        expect(res.user.email, 'kader.melati@vidi-vaxly.local');
        expect(res.user.role, UserRole.staff);
        expect(await mockTokenStorage.hasToken(), isTrue);
      },
    );

    test(
      'Allows login with seeded staff perawat.gajahmada and password123',
      () async {
        final res = await mockRepo.login(
          email: 'perawat.gajahmada@vidi-vaxly.local',
          password: 'password123',
        );
        expect(res.user.email, 'perawat.gajahmada@vidi-vaxly.local');
        expect(res.user.role, UserRole.staff);
        expect(await mockTokenStorage.hasToken(), isTrue);
      },
    );

    test(
      'Allows login with seeded admin super@admin.com and password123',
      () async {
        final res = await mockRepo.login(
          email: 'super@admin.com',
          password: 'password123',
        );
        expect(res.user.email, 'super@admin.com');
        expect(res.user.role, UserRole.admin);
        expect(await mockTokenStorage.hasToken(), isTrue);
      },
    );

    test('Rejects invalid password with 401 AppException', () async {
      try {
        await mockRepo.login(
          email: 'kader.melati@vidi-vaxly.local',
          password: 'wrong_password',
        );
        fail('Should throw AppException');
      } on AppException catch (e) {
        expect(e.statusCode, 401);
        expect(e.code, AppErrorCode.unauthorized);
        expect(e.message, 'Wrong email or password');
      }
      expect(await mockTokenStorage.hasToken(), isFalse);
    });

    test('Rejects email containing guardian with 403 AppException', () async {
      try {
        await mockRepo.login(
          email: 'guardian.parent@vidi-vaxly.local',
          password: 'password123',
        );
        fail('Should throw AppException');
      } on AppException catch (e) {
        expect(e.statusCode, 403);
        expect(e.code, AppErrorCode.forbidden);
        expect(e.message, contains('Access restricted'));
      }
      expect(await mockTokenStorage.hasToken(), isFalse);
    });
  });
}
