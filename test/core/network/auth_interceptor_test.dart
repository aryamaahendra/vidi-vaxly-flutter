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
  late Dio mainDio;
  late Dio refreshDio;
  late List<String> requestedPaths;
  bool authFailedCalled = false;

  setUp(() {
    tokenStorage = FakeTokenStorage(
      accessToken: 'initial_access',
      refreshToken: 'initial_refresh',
    );
    requestedPaths = [];
    authFailedCalled = false;

    mainDio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    refreshDio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));

    mainDio.interceptors.add(
      AuthInterceptor(
        dio: mainDio,
        refreshDio: refreshDio,
        tokenStorage: tokenStorage,
        onAuthFailed: () {
          authFailedCalled = true;
        },
      ),
    );
  });

  test(
    'A 401 triggers exactly one refresh, then retries the original request',
    () async {
      int testAttempts = 0;
      int refreshAttempts = 0;

      mainDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        requestedPaths.add(options.path);
        if (options.path == '/protected') {
          testAttempts++;
          if (testAttempts == 1) {
            // First attempt fails with 401
            return jsonResponse({'message': 'Unauthorized'}, 401);
          }
          // Retried attempt succeeds with new token
          expect(options.headers['Authorization'], 'Bearer new_access_token');
          return jsonResponse({'success': true}, 200);
        }
        return jsonResponse({}, 404);
      });

      refreshDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        if (options.path == AppConfig.refreshEndpoint) {
          refreshAttempts++;
          return jsonResponse({
            'access_token': 'new_access_token',
            'refresh_token': 'new_refresh_token',
          }, 200);
        }
        return jsonResponse({}, 404);
      });

      final response = await mainDio.get<Map<String, dynamic>>('/protected');

      expect(response.statusCode, 200);
      expect(response.data?['success'], isTrue);
      expect(refreshAttempts, 1);
      expect(testAttempts, 2);
      expect(await tokenStorage.getAccessToken(), 'new_access_token');
      expect(await tokenStorage.getRefreshToken(), 'new_refresh_token');
    },
  );

  test('Concurrent 401s share one refresh', () async {
    int refreshCallCount = 0;
    int protectedCallCount = 0;

    mainDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      if (options.path.startsWith('/item/')) {
        protectedCallCount++;
        if (!options.headers['Authorization'].toString().contains(
          'shared_new_token',
        )) {
          // Fail before token refresh
          return jsonResponse({'message': 'Unauthorized'}, 401);
        }
        return jsonResponse({'id': options.path}, 200);
      }
      return jsonResponse({}, 404);
    });

    refreshDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      if (options.path == AppConfig.refreshEndpoint) {
        refreshCallCount++;
        // Small delay to ensure concurrent requests overlap during refresh
        await Future<void>.delayed(const Duration(milliseconds: 30));
        return jsonResponse({
          'access_token': 'shared_new_token',
          'refresh_token': 'shared_new_refresh',
        }, 200);
      }
      return jsonResponse({}, 404);
    });

    // Fire two requests concurrently
    final results = await Future.wait([
      mainDio.get<Map<String, dynamic>>('/item/1'),
      mainDio.get<Map<String, dynamic>>('/item/2'),
    ]);

    expect(results[0].statusCode, 200);
    expect(results[1].statusCode, 200);
    expect(
      refreshCallCount,
      1,
      reason: 'Concurrent 401s must share a single refresh call',
    );
    expect(protectedCallCount, 4); // 2 initial 401s + 2 retried 200s
  });

  test(
    'A failed refresh clears tokens and sets the session to unauthenticated',
    () async {
      mainDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({'message': 'Unauthorized'}, 401);
      });

      refreshDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({'message': 'Invalid refresh token'}, 401);
      });

      expect(
        () => mainDio.get<Map<String, dynamic>>('/protected'),
        throwsA(isA<DioException>()),
      );

      // Wait a tick for async error handlers to settle
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(authFailedCalled, isTrue);
      expect(await tokenStorage.getAccessToken(), isNull);
      expect(await tokenStorage.getRefreshToken(), isNull);
    },
  );

  test('A 401 from the refresh endpoint itself does not loop', () async {
    int mainRefreshAttempts = 0;

    mainDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      if (options.path == AppConfig.refreshEndpoint) {
        mainRefreshAttempts++;
        return jsonResponse({'message': 'Refresh expired'}, 401);
      }
      return jsonResponse({}, 404);
    });

    expect(
      () => mainDio.post<Map<String, dynamic>>(AppConfig.refreshEndpoint),
      throwsA(isA<DioException>()),
    );

    await Future<void>.delayed(const Duration(milliseconds: 20));

    // Must attempt only once, not recursively retry
    expect(mainRefreshAttempts, 1);
    expect(authFailedCalled, isTrue);
    expect(await tokenStorage.getAccessToken(), isNull);
  });

  test('A request already marked retried is not retried again', () async {
    int calls = 0;

    mainDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      calls++;
      return jsonResponse({'message': 'Still unauthorized'}, 401);
    });

    refreshDio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      fail('Refresh should not be called when request is already retried');
    });

    expect(
      () => mainDio.get<Map<String, dynamic>>(
        '/protected',
        options: Options(extra: {'retried': true}),
      ),
      throwsA(isA<DioException>()),
    );

    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(calls, 1);
  });
}
