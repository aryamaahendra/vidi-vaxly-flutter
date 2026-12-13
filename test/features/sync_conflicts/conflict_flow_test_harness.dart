import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/connectivity/connectivity_provider.dart';
import 'package:my_app/core/connectivity/connectivity_source.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';
import 'package:my_app/shared/models/user.dart';

import '../../helpers/forui_test_wrapper.dart';

class FakeConflictHttpClientAdapter implements HttpClientAdapter {
  FakeConflictHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakeTokenStorage extends TokenStorage {
  @override
  Future<String?> getToken() async => 'fake-token';
}

class _FakeConnectivitySource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

class _OnlineConnectivityNotifier extends ConnectivityNotifier {
  @override
  ConnectivityState build() =>
      const ConnectivityState(isDeviceOnline: true, isManualOffline: false);
}

class _AuthenticatedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => SessionAuthenticated(
    CurrentUser(
      id: 'user-1',
      email: 'staff@example.com',
      name: 'Staff',
      role: UserRole.values.first,
      status: UserStatus.values.first,
    ),
  );
}

ResponseBody conflictJsonResponse(Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody emptyConflictPullResponse() => conflictJsonResponse({
  'children': <dynamic>[],
  'visits': <dynamic>[],
  'removedChildIds': <dynamic>[],
  'hasMore': false,
  'nextCursor': 'cursor-1',
  'serverTime': '2026-12-13T00:00:00Z',
});

Widget buildConflictFlowTestApp(
  AppDatabase db,
  FakeConflictHttpClientAdapter adapter,
) {
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
  dio.httpClientAdapter = adapter;

  return ForuiTestWrapper(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      connectivityProvider.overrideWith(() => _OnlineConnectivityNotifier()),
      apiClientProvider.overrideWithValue(
        ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      ),
      connectivitySourceProvider.overrideWithValue(_FakeConnectivitySource()),
      sessionProvider.overrideWith(() => _AuthenticatedSessionNotifier()),
    ],
    child: const SyncConflictsScreen(),
  );
}
