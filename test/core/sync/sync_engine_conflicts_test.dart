import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/connectivity/connectivity_provider.dart';
import 'package:my_app/core/connectivity/connectivity_source.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/sync/sync_engine.dart';
import 'package:my_app/shared/models/user.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer createContainer(_FakeHttpClientAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.httpClientAdapter = adapter;

    return ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        connectivityProvider.overrideWith(() => _OnlineConnectivityNotifier()),
        apiClientProvider.overrideWithValue(
          ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
        ),
        connectivitySourceProvider.overrideWithValue(_FakeConnectivitySource()),
        sessionProvider.overrideWith(() => _AuthenticatedSessionNotifier()),
      ],
    );
  }

  test(
    'records conflict and dependency_failed without blocking unrelated ops',
    () async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-1',
              type: 'create_child',
              targetClientId: const Value('child-c1'),
              payloadJson: jsonEncode({'fullName': 'Budi'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-2',
              type: 'create_visit',
              targetClientId: const Value('visit-c1'),
              payloadJson: jsonEncode({'childClientId': 'child-c1'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-3',
              type: 'create_child',
              targetClientId: const Value('child-c2'),
              payloadJson: jsonEncode({'fullName': 'Siti'}),
            ),
          );

      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          return ResponseBody.fromString(
            jsonEncode({
              'results': [
                {
                  'operationId': 'op-1',
                  'status': 'conflict',
                  'error': {
                    'code': 'DUPLICATE_CHILD_NIK',
                    'message': 'NIK already exists',
                    'serverRecord': {'id': 'srv-child-1', 'fullName': 'Budi'},
                    'existingImmunizations': [
                      {'vaccineCode': 'BCG', 'doseNumber': 1},
                    ],
                  },
                },
                {
                  'operationId': 'op-2',
                  'status': 'dependency_failed',
                  'error': {
                    'code': 'UPSTREAM_FAILED',
                    'message': 'Waiting on child-c1',
                  },
                },
                {
                  'operationId': 'op-3',
                  'status': 'applied',
                  'serverId': 'srv-child-2',
                  'version': 1,
                },
              ],
            }),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({
            'children': [],
            'visits': [],
            'removedChildIds': [],
            'hasMore': false,
            'nextCursor': 'c1',
            'serverTime': '2026-12-13T00:00:00Z',
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final container = createContainer(adapter);
      addTearDown(container.dispose);

      await container.read(syncEngineProvider.notifier).syncNow();
      expect(
        container.read(syncEngineProvider).errorMessage,
        isNull,
        reason: 'status=${container.read(syncEngineProvider).status}',
      );

      final rows = await db.select(db.syncOutbox).get();
      expect(rows.length, 2);

      final op1 = rows.firstWhere((r) => r.operationId == 'op-1');
      expect(op1.status, 'conflict');
      expect(op1.errorCode, 'DUPLICATE_CHILD_NIK');
      expect(op1.errorMessage, 'NIK already exists');
      expect(op1.serverRecordJson, contains('srv-child-1'));
      expect(op1.existingImmunizationsJson, contains('BCG'));

      final op2 = rows.firstWhere((r) => r.operationId == 'op-2');
      expect(op2.status, 'dependency_failed');
      expect(op2.errorCode, 'UPSTREAM_FAILED');

      expect(rows.any((r) => r.operationId == 'op-3'), isFalse);
      expect(container.read(syncEngineProvider).conflictCount, 1);
    },
  );

  test('VISIT_ALREADY_COMMITTED auto-reconciles local Visit and discards outbox edit', () async {
    await db
        .into(db.cachedVisits)
        .insert(
          CachedVisitsCompanion.insert(
            localId: 'local-visit-1',
            serverId: const Value('srv-visit-1'),
            childServerId: const Value('srv-child-1'),
            visitDate: const Value('2026-12-13'),
            status: const Value('UNCOMMITTED'),
            version: const Value(1),
            rawJson: jsonEncode({
              'id': 'srv-visit-1',
              'status': 'UNCOMMITTED',
              'version': 1,
            }),
          ),
        );

    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            userId: 'user-1',
            operationId: 'op-visit-update',
            type: 'update_visit',
            targetServerId: const Value('srv-visit-1'),
            payloadJson: jsonEncode({'visitDate': '2026-12-13'}),
          ),
        );

    final adapter = _FakeHttpClientAdapter((options) async {
      if (options.path.contains('/sync/push')) {
        return ResponseBody.fromString(
          jsonEncode({
            'results': [
              {
                'operationId': 'op-visit-update',
                'status': 'conflict',
                'error': {
                  'code': 'VISIT_ALREADY_COMMITTED',
                  'message': 'Visit is already committed',
                  'serverRecord': {
                    'id': 'srv-visit-1',
                    'status': 'COMMITTED',
                    'version': 2,
                  },
                },
              },
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      return ResponseBody.fromString(
        jsonEncode({'items': [], 'hasMore': false, 'nextCursor': 'c1'}),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });

    final container = createContainer(adapter);
    addTearDown(container.dispose);

    await container.read(syncEngineProvider.notifier).syncNow();

    final outboxRows = await db.select(db.syncOutbox).get();
    expect(outboxRows, isEmpty);

    final visits = await db.select(db.cachedVisits).get();
    expect(visits.single.status, 'COMMITTED');
    expect(visits.single.version, 2);

    final syncState = container.read(syncEngineProvider);
    expect(syncState.conflictCount, 0);
    expect(syncState.lastNotice?.message, contains('immutable'));
  });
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
      email: 'kader@example.com',
      name: 'Kader Test',
      role: UserRole.values.first,
      status: UserStatus.values.first,
    ),
  );
}
