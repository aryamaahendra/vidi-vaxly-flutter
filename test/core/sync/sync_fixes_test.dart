import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_push_handler.dart';
import 'package:aldol/core/sync/sync_state.dart';
import 'package:aldol/shared/models/create_visit_request.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/visits_repository.dart';

import '../../helpers/fake_token_storage.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _FakeConnectivitySource implements ConnectivitySource {
  bool connected = true;
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> isConnected() async => connected;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  Future<void> dispose() async {
    await _controller.close();
  }
}

const _testUser = CurrentUser(
  id: 'user-1',
  name: 'Kader Melati',
  email: 'kader@example.com',
  role: UserRole.staff,
  status: UserStatus.active,
  facilities: [],
);

void main() {
  test(
    'SyncEngine skips sync and stays paused when syncPausedProvider is true',
    () async {
      final fakeSource = _FakeConnectivitySource();
      addTearDown(fakeSource.dispose);

      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({'items': []});
      });
      final apiClient = ApiClient(tokenStorage: FakeTokenStorage())
        ..dio.httpClientAdapter = adapter;

      final container = ProviderContainer(
        overrides: [
          connectivitySourceProvider.overrideWithValue(fakeSource),
          databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
          apiClientProvider.overrideWithValue(apiClient),
          tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
        ],
      );
      addTearDown(container.dispose);

      container.read(sessionProvider.notifier).setAuthenticated(_testUser);
      await container.read(syncEngineProvider.notifier).syncNow();
      container.read(syncPausedProvider.notifier).pause();
      adapter.requests.clear();

      await container.read(syncEngineProvider.notifier).syncNow();

      expect(
        container.read(syncEngineProvider).status,
        SyncStatus.pausedAuthRequired,
      );
      expect(adapter.requests, isEmpty);
    },
  );

  test('SyncEngine pull updates promoted provisional child and visit without UNIQUE(server_id) crash', () async {
    final fakeSource = _FakeConnectivitySource();
    addTearDown(fakeSource.dispose);

    final adapter = _FakeHttpClientAdapter((options) async {
      if (options.path.contains('/sync/pull')) {
        return _jsonResponse({
          'nextCursor': 'cursor-2',
          'hasMore': false,
          'children': [
            {
              'id': 'srv-child-1',
              'clientId': 'cli-child-1',
              'medicalRecordId': 'KMS-2026-0100',
              'fullName': 'Anak Promoted Updated',
              'version': 2,
            },
          ],
          'visits': [
            {
              'id': 'srv-visit-1',
              'clientId': 'cli-visit-1',
              'childId': 'srv-child-1',
              'visitDate': '2026-12-01T00:00:00.000Z',
              'status': 'COMMITTED',
              'version': 2,
            },
          ],
        });
      }
      return _jsonResponse({});
    });
    final apiClient = ApiClient(tokenStorage: FakeTokenStorage())
      ..dio.httpClientAdapter = adapter;

    final container = ProviderContainer(
      overrides: [
        connectivitySourceProvider.overrideWithValue(fakeSource),
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
        apiClientProvider.overrideWithValue(apiClient),
        tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
      ],
    );
    addTearDown(container.dispose);

    final db = container.read(appDatabaseProvider);
    await db
        .into(db.cachedChildren)
        .insert(
          CachedChildrenCompanion.insert(
            localId: 'cli-child-1',
            serverId: const Value('srv-child-1'),
            clientId: const Value('cli-child-1'),
            medicalRecordId: const Value('KMS-2026-0100'),
            fullName: 'Anak Promoted',
            isProvisional: const Value(false),
            rawJson: jsonEncode({
              'id': 'srv-child-1',
              'fullName': 'Anak Promoted',
            }),
          ),
        );
    await db
        .into(db.cachedVisits)
        .insert(
          CachedVisitsCompanion.insert(
            localId: 'cli-visit-1',
            serverId: const Value('srv-visit-1'),
            clientId: const Value('cli-visit-1'),
            childServerId: const Value('srv-child-1'),
            status: const Value('UNCOMMITTED'),
            rawJson: jsonEncode({'id': 'srv-visit-1', 'status': 'UNCOMMITTED'}),
          ),
        );

    container.read(sessionProvider.notifier).setAuthenticated(_testUser);
    await container.read(syncEngineProvider.notifier).syncNow();

    expect(container.read(syncEngineProvider).status, SyncStatus.idle);
    final child = await (db.select(
      db.cachedChildren,
    )..where((t) => t.serverId.equals('srv-child-1'))).getSingle();
    expect(child.localId, 'cli-child-1');
    expect(child.fullName, 'Anak Promoted Updated');
    expect(child.version, 2);

    final visit = await (db.select(
      db.cachedVisits,
    )..where((t) => t.serverId.equals('srv-visit-1'))).getSingle();
    expect(visit.localId, 'cli-visit-1');
    expect(visit.status, 'COMMITTED');
  });

  test('ChildrenRepository offline lookupTriage hydrates growth, visits, and cached status', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db
        .into(db.cachedChildren)
        .insert(
          CachedChildrenCompanion.insert(
            localId: 'child-1',
            serverId: const Value('child-1'),
            medicalRecordId: const Value('KMS-2026-0009'),
            fullName: 'Budi',
            rawJson: jsonEncode({
              'id': 'child-1',
              'name': 'Budi',
              'sex': 'MALE',
              'dateOfBirth': '2025-01-01T00:00:00.000Z',
              'medicalRecordId': 'KMS-2026-0009',
              'active': true,
              'wilayah': {'id': 'w-1', 'name': 'Desa Melati'},
            }),
          ),
        );

    await db
        .into(db.cachedVisits)
        .insert(
          CachedVisitsCompanion.insert(
            localId: 'visit-1',
            serverId: const Value('visit-1'),
            childServerId: const Value('child-1'),
            visitDate: const Value('2026-11-10T00:00:00.000Z'),
            status: const Value('COMMITTED'),
            rawJson: jsonEncode({
              'id': 'visit-1',
              'visitDate': '2026-11-10T00:00:00.000Z',
              'facility': {'name': 'Posyandu Melati'},
              'growthMeasurement': {'weightKg': 9.4, 'heightCm': 74.5},
              'immunizations': [
                {'vaccineName': 'Polio 2'},
              ],
            }),
          ),
        );

    await db
        .into(db.readCache)
        .insert(
          ReadCacheCompanion.insert(
            cacheKey: 'immunization_status_child-1',
            payloadJson: jsonEncode({
              'childId': 'child-1',
              'childOverallStatus': 'overdue',
              'vaccines': [],
              'overdueDoses': [],
              'nextDueDoses': [],
              'seriesCompletion': {
                'isComplete': false,
                'totalSeries': 5,
                'completedSeries': 3,
              },
            }),
            fetchedAt: DateTime.now(),
          ),
        );

    final repo = ChildrenRepository(db: db, isEffectivelyOnline: () => false);

    final triage = await repo.lookupTriage('KMS-2026-0009');
    expect(triage, isNotNull);
    expect(triage!.latestGrowthMeasurement?.weightKg, 9.4);
    expect(triage.latestGrowthMeasurement?.heightCm, 74.5);
    expect(triage.recentVisits, hasLength(1));
    expect(triage.recentVisits.first.facilityName, 'Posyandu Melati');
    expect(triage.recentVisits.first.administeredVaccines, ['Polio 2']);
    expect(
      triage.immunizationStatus.childOverallStatus,
      ChildOverallStatus.overdue,
    );
    // Series completion stays separate from administered dose count.
    expect(triage.immunizationStatus.dosesCompleted, 1);
    expect(triage.immunizationStatus.seriesCompletion?.completedSeries, 3);
    expect(triage.immunizationStatus.seriesCompletion?.totalSeries, 5);
  });

  test(
    'VisitsRepository throws AmbiguousWriteTimeoutException on receiveTimeout',
    () async {
      final adapter = _FakeHttpClientAdapter((options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
        );
      });
      final apiClient = ApiClient(tokenStorage: FakeTokenStorage())
        ..dio.httpClientAdapter = adapter;

      final repo = VisitsRepository(
        apiClient: apiClient,
        isEffectivelyOnline: () => true,
      );

      await expectLater(
        () => repo.createVisit(
          CreateVisitRequest(
            childId: 'child-1',
            facilityId: 'fac-1',
            visitDate: DateTime(2026, 12, 1),
          ),
          idempotencyKey: 'idem-1',
        ),
        throwsA(isA<AmbiguousWriteTimeoutException>()),
      );
    },
  );

  test('SyncPushHandler pushes eligible rows past backoff rows and skips upstream conflicts', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final futureRetry = DateTime.now().add(const Duration(minutes: 5));
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-conflict',
            userId: 'user-1',
            type: 'create_child',
            targetClientId: const Value('child-blocked'),
            payloadJson: jsonEncode({'fullName': 'Blocked'}),
            status: const Value('conflict'),
            createdAt: Value(DateTime.now()),
          ),
        );
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-backoff',
            userId: 'user-1',
            type: 'create_child',
            targetClientId: const Value('child-backoff'),
            payloadJson: jsonEncode({'fullName': 'Backoff'}),
            status: const Value('pending'),
            nextRetryAt: Value(futureRetry),
            createdAt: Value(DateTime.now()),
          ),
        );
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-downstream-blocked',
            userId: 'user-1',
            type: 'create_visit',
            targetClientId: const Value('visit-blocked'),
            payloadJson: jsonEncode({'childClientId': 'child-blocked'}),
            status: const Value('pending'),
            createdAt: Value(DateTime.now()),
          ),
        );
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-eligible',
            userId: 'user-1',
            type: 'create_child',
            targetClientId: const Value('child-ok'),
            payloadJson: jsonEncode({'fullName': 'Ready'}),
            status: const Value('pending'),
            createdAt: Value(DateTime.now()),
          ),
        );

    final pushedOpIds = <String>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.httpClientAdapter = _FakeHttpClientAdapter((options) async {
      final ops =
          (options.data as Map<String, dynamic>)['operations'] as List<dynamic>;
      for (final op in ops.whereType<Map<String, dynamic>>()) {
        pushedOpIds.add(op['operationId'] as String);
      }
      return _jsonResponse({
        'results': [
          {
            'operationId': 'op-eligible',
            'status': 'applied',
            'serverId': 'srv-ok',
            'version': 1,
          },
        ],
      });
    });

    await SyncPushHandler.runPush(db, dio, 'user-1');

    expect(pushedOpIds, ['op-eligible']);
  });

  test('isPreSendConnectionError excludes DioExceptionType.unknown', () {
    final req = RequestOptions(path: '/test');
    expect(
      isPreSendConnectionError(
        DioException(
          requestOptions: req,
          type: DioExceptionType.connectionError,
        ),
      ),
      isTrue,
    );
    expect(
      isPreSendConnectionError(
        DioException(
          requestOptions: req,
          type: DioExceptionType.connectionTimeout,
        ),
      ),
      isTrue,
    );
    expect(
      isPreSendConnectionError(
        DioException(requestOptions: req, type: DioExceptionType.unknown),
      ),
      isFalse,
    );
  });
}
