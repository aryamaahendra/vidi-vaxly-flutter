import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/network/auth_interceptor.dart';

import '../../helpers/fake_token_storage.dart';

/// In-memory Dio adapter allowing test-specific routing and responses without mocking libraries.
class FakeHttpClientAdapter implements HttpClientAdapter {
  FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(Map<String, dynamic> data, int statusCode) {
  final jsonString = jsonEncode(data);
  return ResponseBody.fromString(
    jsonString,
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late FakeTokenStorage tokenStorage;
  late Dio dio;
  int authFailedCount = 0;

  setUp(() {
    tokenStorage = FakeTokenStorage(token: 'active_session_token_123');
    authFailedCount = 0;

    dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    dio.interceptors.add(
      AuthInterceptor(
        tokenStorage: tokenStorage,
        onAuthFailed: () {
          authFailedCount++;
        },
      ),
    );
  });

  test(
    'Attaches Authorization: Bearer <token> on authenticated routes',
    () async {
      RequestOptions? capturedOptions;

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        capturedOptions = options;
        return jsonResponse({'status': 'ok'}, 200);
      });

      await dio.get<Map<String, dynamic>>('/api/v1/auth/me');

      expect(capturedOptions, isNotNull);
      expect(
        capturedOptions!.headers['Authorization'],
        'Bearer active_session_token_123',
      );
    },
  );

  test('Skips Authorization header on sign-in endpoint', () async {
    RequestOptions? capturedOptions;

    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      capturedOptions = options;
      return jsonResponse({'token': 'new_token'}, 200);
    });

    await dio.post<Map<String, dynamic>>(
      AppConfig.signInEmailEndpoint,
      data: {'email': 'test@test.com', 'password': 'pass'},
    );

    expect(capturedOptions, isNotNull);
    expect(capturedOptions!.headers.containsKey('Authorization'), isFalse);
  });

  test('A 401 on an authenticated route clears token storage and calls onAuthFailed', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'error': {'code': 'UNAUTHORIZED', 'message': 'Session expired'},
      }, 401);
    });

    expect(await tokenStorage.hasToken(), isTrue);

    try {
      await dio.get<Map<String, dynamic>>('/api/v1/children');
      fail('Should throw DioException');
    } on DioException {
      // expected
    }

    // Verify token cleared and callback invoked once
    expect(await tokenStorage.hasToken(), isFalse);
    expect(authFailedCount, 1);
  });

  test(
    'Concurrent 401s deduplicate and trigger only one storage clear',
    () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return jsonResponse({
          'error': {'code': 'UNAUTHORIZED', 'message': 'Invalid token'},
        }, 401);
      });

      final futures = [
        dio.get<Map<String, dynamic>>('/api/v1/children'),
        dio.get<Map<String, dynamic>>('/api/v1/facilities/my'),
        dio.get<Map<String, dynamic>>('/api/v1/meta/catalogs'),
      ];

      await Future.wait(
        futures.map((f) => f.then<dynamic>((v) => v, onError: (_) => null)),
      );

      expect(await tokenStorage.hasToken(), isFalse);
      expect(authFailedCount, 1);
    },
  );
  test('Sequential 401s across sessions can re-trigger wipe after active wipe resets', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'error': {'code': 'UNAUTHORIZED', 'message': 'Invalid token'},
      }, 401);
    });

    try {
      await dio.get<Map<String, dynamic>>('/api/v1/children');
    } on DioException {
      // expected
    }
    expect(authFailedCount, 1);

    // Simulate user logging back in with a new token
    await tokenStorage.saveToken('new_session_token');
    expect(await tokenStorage.hasToken(), isTrue);

    // Second 401 in a future session should trigger wipe and callback again
    try {
      await dio.get<Map<String, dynamic>>('/api/v1/children');
    } on DioException {
      // expected
    }
    expect(authFailedCount, 2);
    expect(await tokenStorage.hasToken(), isFalse);
  });

  test(
    'A 401 from sign-in endpoint does not clear token or call onAuthFailed',
    () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {'code': 'UNAUTHORIZED', 'message': 'Invalid credentials'},
        }, 401);
      });

      expect(
        () => dio.post<Map<String, dynamic>>(
          AppConfig.signInEmailEndpoint,
          data: {'email': 'test@test.com', 'password': 'wrong'},
        ),
        throwsA(isA<DioException>()),
      );

      expect(await tokenStorage.hasToken(), isTrue);
      expect(authFailedCount, 0);
    },
  );

  test(
    'A 401 from sign-out endpoint does not clear token or call onAuthFailed',
    () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {
            'code': 'UNAUTHORIZED',
            'message': 'Session expired on logout',
          },
        }, 401);
      });

      expect(
        () => dio.post<dynamic>(AppConfig.signOutEndpoint),
        throwsA(isA<DioException>()),
      );

      expect(await tokenStorage.hasToken(), isTrue);
      expect(authFailedCount, 0);
    },
  );

  test('A 401 from a route containing endpoint as a prefix/substring does wipe token', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      return jsonResponse({
        'error': {'code': 'UNAUTHORIZED', 'message': 'Unauthorized'},
      }, 401);
    });

    // Path that shares substring but is not the exact endpoint
    try {
      await dio.get<Map<String, dynamic>>(
        '${AppConfig.signInEmailEndpoint}/verification-check',
      );
    } on DioException {
      // expected
    }

    expect(await tokenStorage.hasToken(), isFalse);
    expect(authFailedCount, 1);
  });
}
