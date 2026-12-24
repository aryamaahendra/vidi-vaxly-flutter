import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/offline_read_helper.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_pull_handler.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/immunization_status_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';
import 'package:aldol/shared/repositories/visits_repository.dart';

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

  void setConnected(bool value) {
    connected = value;
    _controller.add(value);
  }

  @override
  Future<bool> isConnected() async => connected;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;
}

class _FakeTokenStorage implements TokenStorage {
  Future<void> clearAll() async {}

  @override
  Future<void> clearToken() async {}

  @override
  Future<void> clearUserSnapshot() async {}

  @override
  Future<String?> getToken() async => 'test-token';

  @override
  Future<CurrentUser?> getUserSnapshot() async => null;

  @override
  Future<bool> hasToken() async => true;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> saveUserSnapshot(CurrentUser user) async {}
}

const _testUser = CurrentUser(
  id: 'user-1',
  email: 'kader@example.com',
  name: 'Kader Melati',
  role: UserRole.staff,
  status: UserStatus.active,
  facilities: [],
);

Map<String, dynamic> _childJson(
  String id,
  String name,
  String mrn, {
  int version = 1,
}) => {
  'id': id,
  'medicalRecordId': mrn,
  'name': name,
  'fullName': name,
  'nik': '3201010101240001',
  'sex': 'FEMALE',
  'dateOfBirth': '2024-01-15T00:00:00.000Z',
  'birthWeightGrams': 3100,
  'birthLengthCm': 49.0,
  'wilayahId': 'wil-1',
  'wilayah': {'id': 'wil-1', 'name': 'Desa Melati', 'level': 'DESA'},
  'facilityId': 'fac-1',
  'facilityName': 'Puskesmas Melati',
  'active': true,
  'version': version,
  'guardians': <dynamic>[],
};

Map<String, dynamic> _visitJson(String id, String childId, {int version = 1}) =>
    {
      'id': id,
      'childId': childId,
      'facilityId': 'fac-1',
      'recordedById': 'user-1',
      'active': true,
      'facility': {'id': 'fac-1', 'name': 'Puskesmas Melati'},
      'recordedBy': {'id': 'user-1', 'name': 'Kader Melati'},
      'visitDate': '2024-06-01T09:00:00.000Z',
      'recordedAt': '2024-06-01T09:00:00.000Z',
      'createdAt': '2024-06-01T09:00:00.000Z',
      'updatedAt': '2024-06-01T09:00:00.000Z',
      'status': 'COMMITTED',
      'version': version,
      'immunizations': <dynamic>[],
      'kipiReports': <dynamic>[],
    };

Map<String, dynamic> _scheduleJson(String id) => {
  'id': id,
  'title': 'Posyandu Melati Juni',
  'facilityId': 'fac-1',
  'facilityName': 'Puskesmas Melati',
  'wilayahId': 'wil-1',
  'wilayahName': 'Desa Melati',
  'scheduledDate': '2026-06-15T08:00:00.000Z',
  'status': 'SCHEDULED',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late _FakeConnectivitySource connectivity;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    connectivity = _FakeConnectivitySource();
  });

  tearDown(() async {
    await db.close();
  });

  ProviderContainer createContainer(_FakeHttpClientAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3090'));
    dio.httpClientAdapter = adapter;
    final tokenStorage = _FakeTokenStorage();
    final apiClient = ApiClient(dio: dio, tokenStorage: tokenStorage);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        connectivitySourceProvider.overrideWithValue(connectivity),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        apiClientProvider.overrideWithValue(apiClient),
      ],
    );
    container.read(sessionProvider.notifier).setAuthenticated(_testUser);
    return container;
  }

  test('multi-page bootstrap and delta cursor advancement', () async {
    final adapter = _FakeHttpClientAdapter((options) async {
      final cursor = options.queryParameters['cursor'];
      expect(options.queryParameters['limit'], 100);
      expect(options.queryParameters.containsKey('facilityId'), isFalse);

      if (cursor == null) {
        return _jsonResponse({
          'hasMore': true,
          'nextCursor': 'cursor-page-2',
          'catalogs': {
            'vaccines': [
              {'id': 'vac-1', 'name': 'BCG'},
            ],
            'reactionTypes': [
              {'id': 'rt-1', 'name': 'Demam'},
            ],
            'wilayah': [
              {'id': 'wil-1', 'name': 'Desa Melati'},
            ],
            'facilities': [
              {'id': 'fac-1', 'name': 'Puskesmas Melati'},
            ],
          },
          'posyanduSchedules': [_scheduleJson('sched-1')],
          'children': [
            _childJson('child-1', 'Siti Aminah', 'MRN-001', version: 2),
          ],
          'visits': [_visitJson('visit-1', 'child-1', version: 3)],
        });
      }
      if (cursor == 'cursor-page-2') {
        return _jsonResponse({
          'hasMore': false,
          'nextCursor': 'cursor-final',
          'children': [
            _childJson('child-2', 'Budi Santoso', 'MRN-002', version: 1),
          ],
        });
      }
      return _jsonResponse({
        'hasMore': false,
        'nextCursor': 'cursor-delta-2',
        'children': [
          _childJson('child-1', 'Siti Aminah Updated', 'MRN-001', version: 3),
        ],
      });
    });

    final container = createContainer(adapter);
    addTearDown(container.dispose);

    await container.read(syncEngineProvider.notifier).syncNow();

    final children = await db.select(db.cachedChildren).get();
    expect(children.length, 2);
    expect(children.firstWhere((c) => c.localId == 'child-1').version, 2);

    final visits = await db.select(db.cachedVisits).get();
    expect(visits.length, 1);
    expect(visits.first.version, 3);

    final syncState = await (db.select(
      db.syncStates,
    )..where((t) => t.userId.equals('user-1'))).getSingle();
    expect(syncState.cursor, 'cursor-final');

    // Subsequent delta pull uses 'cursor-final' and advances to 'cursor-delta-2'
    await container.read(syncEngineProvider.notifier).syncNow();
    final updatedState = await (db.select(
      db.syncStates,
    )..where((t) => t.userId.equals('user-1'))).getSingle();
    expect(updatedState.cursor, 'cursor-delta-2');
    final updatedChild = await (db.select(
      db.cachedChildren,
    )..where((t) => t.localId.equals('child-1'))).getSingle();
    expect(updatedChild.fullName, 'Siti Aminah Updated');
    expect(updatedChild.version, 3);
  });

  test('resetRequired clears synced tables, preserves outbox, and restarts bootstrap', () async {
    await db
        .into(db.cachedChildren)
        .insert(
          CachedChildrenCompanion.insert(
            localId: 'old-child',
            fullName: 'Old Child',
            rawJson: jsonEncode(
              _childJson('old-child', 'Old Child', 'MRN-OLD'),
            ),
          ),
        );
    await db
        .into(db.cachedChildren)
        .insert(
          CachedChildrenCompanion.insert(
            localId: 'prov-child',
            fullName: 'Provisional Child',
            rawJson: jsonEncode(
              _childJson('prov-child', 'Provisional Child', 'MRN-PROV'),
            ),
          ),
        );
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-1',
            userId: 'user-1',
            type: 'create_child',
            targetClientId: const Value('prov-child'),
            payloadJson: '{}',
          ),
        );

    var resetSent = false;
    final adapter = _FakeHttpClientAdapter((options) async {
      if (options.path.contains('/sync/push')) {
        return _jsonResponse({'results': <dynamic>[]});
      }
      if (!resetSent) {
        resetSent = true;
        return _jsonResponse({'resetRequired': true});
      }
      return _jsonResponse({
        'hasMore': false,
        'nextCursor': 'fresh-cursor',
        'children': [_childJson('new-child', 'New Child', 'MRN-NEW')],
      });
    });

    final container = createContainer(adapter);
    addTearDown(container.dispose);

    await container.read(syncEngineProvider.notifier).syncNow();

    final children = await db.select(db.cachedChildren).get();
    final ids = children.map((c) => c.localId).toSet();
    expect(ids, {'prov-child', 'new-child'});
    expect(await db.getPendingOutboxCount(), 1);
  });

  test('removedChildIds removes unreferenced children but protects outbox-referenced ones', () async {
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-protect',
            userId: 'user-1',
            type: 'update_child',
            targetServerId: const Value('child-protected'),
            payloadJson: '{}',
          ),
        );

    final adapter = _FakeHttpClientAdapter((options) async {
      return _jsonResponse({
        'hasMore': false,
        'nextCursor': 'c-1',
        'children': [
          _childJson('child-remove', 'To Remove', 'MRN-R'),
          _childJson('child-protected', 'Protected', 'MRN-P'),
        ],
        'visits': [
          _visitJson('v-remove', 'child-remove'),
          _visitJson('v-protected', 'child-protected'),
        ],
        'removedChildIds': ['child-remove', 'child-protected'],
      });
    });

    final container = createContainer(adapter);
    addTearDown(container.dispose);

    await container.read(syncEngineProvider.notifier).syncNow();

    final children = await db.select(db.cachedChildren).get();
    expect(children.map((c) => c.localId).toList(), ['child-protected']);
    final visits = await db.select(db.cachedVisits).get();
    expect(visits.map((v) => v.localId).toList(), ['v-protected']);
  });

  test('online-first read fallback serves from Drift when offline', () async {
    await db
        .into(db.cachedChildren)
        .insert(
          CachedChildrenCompanion.insert(
            localId: 'child-1',
            serverId: const Value('child-1'),
            medicalRecordId: const Value('MRN-001'),
            nik: const Value('3201010101240001'),
            fullName: 'Siti Aminah',
            rawJson: jsonEncode(
              _childJson('child-1', 'Siti Aminah', 'MRN-001'),
            ),
          ),
        );
    await db
        .into(db.cachedVisits)
        .insert(
          CachedVisitsCompanion.insert(
            localId: 'visit-1',
            serverId: const Value('visit-1'),
            childServerId: const Value('child-1'),
            rawJson: jsonEncode(_visitJson('visit-1', 'child-1')),
          ),
        );
    await db
        .into(db.cachedPosyanduSchedules)
        .insert(
          CachedPosyanduSchedulesCompanion.insert(
            id: 'sched-1',
            facilityId: const Value('fac-1'),
            status: const Value('SCHEDULED'),
            rawJson: jsonEncode(_scheduleJson('sched-1')),
          ),
        );

    final adapter = _FakeHttpClientAdapter((_) async {
      throw StateError('Should not hit network when offline');
    });
    final container = createContainer(adapter);
    addTearDown(container.dispose);

    container.read(connectivityProvider);
    connectivity.setConnected(false);
    await Future<void>.delayed(Duration.zero);

    final childrenRepo = container.read(childrenRepositoryProvider);
    final roster = await childrenRepo.getChildren(search: 'MRN-001');
    expect(roster.items.length, 1);
    expect(roster.items.first.name, 'Siti Aminah');
    expect(container.read(servingCachedDataProvider), isTrue);

    final detail = await childrenRepo.getChild('child-1');
    expect(detail.id, 'child-1');

    final triage = await childrenRepo.lookupTriage('MRN-001');
    expect(triage?.id, 'child-1');

    final visitsRepo = container.read(visitsRepositoryProvider);
    final visits = await visitsRepo.getVisits(childId: 'child-1');
    expect(visits.length, 1);

    final schedulesRepo = container.read(posyanduSchedulesRepositoryProvider);
    final schedules = await schedulesRepo.getSchedules();
    expect(schedules.items.length, 1);

    // Overdue & Immunization Status without cache throw 'Available when online'
    final overdueRepo = container.read(overdueRepositoryProvider);
    await expectLater(
      overdueRepo.getOverdue(),
      throwsA(predicate((e) => e.toString().contains('Available when online'))),
    );

    final statusRepo = container.read(immunizationStatusRepositoryProvider);
    await expectLater(
      statusRepo.getStatus('child-1'),
      throwsA(predicate((e) => e.toString().contains('Available when online'))),
    );
  });

  test(
    'lookupReadCacheBatch chunks >500 keys and ignores malformed JSON',
    () async {
      expect(await lookupReadCacheBatch(db, cacheKeys: const []), isEmpty);

      for (var i = 0; i < 520; i++) {
        await upsertReadCache(db, cacheKey: 'k_$i', payload: {'i': i});
      }
      await db
          .into(db.readCache)
          .insert(
            ReadCacheCompanion.insert(
              cacheKey: 'k_bad',
              payloadJson: '{not-json',
              fetchedAt: DateTime.now().toUtc(),
            ),
          );

      final keys = [for (var i = 0; i < 520; i++) 'k_$i', 'k_bad', 'k_missing'];
      final results = await lookupReadCacheBatch(db, cacheKeys: keys);
      expect(results.length, 520);
      expect(results['k_0']?['i'], 0);
      expect(results['k_519']?['i'], 519);
      expect(results.containsKey('k_bad'), isFalse);
      expect(results.containsKey('k_missing'), isFalse);
    },
  );

  test(
    'SyncPullHandler prunes read_cache >30d only when pull completes',
    () async {
      final now = DateTime.now().toUtc();
      await db
          .into(db.readCache)
          .insert(
            ReadCacheCompanion.insert(
              cacheKey: 'old_entry',
              payloadJson: '{"v":1}',
              fetchedAt: now.subtract(const Duration(days: 31)),
            ),
          );
      await db
          .into(db.readCache)
          .insert(
            ReadCacheCompanion.insert(
              cacheKey: 'fresh_entry',
              payloadJson: '{"v":2}',
              fetchedAt: now.subtract(const Duration(days: 29)),
            ),
          );

      // Incomplete/stagnant pull (hasMore: true, no cursor advance) must NOT prune.
      final incompleteDio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = _FakeHttpClientAdapter((_) async {
          return _jsonResponse({'hasMore': true, 'nextCursor': null});
        });
      final incomplete = await SyncPullHandler.runPull(
        db,
        incompleteDio,
        'user-1',
      );
      expect(incomplete.completed, isFalse);
      expect(
        (await db.select(db.readCache).get()).map((r) => r.cacheKey).toSet(),
        {'old_entry', 'fresh_entry'},
      );

      // Completed pull (hasMore: false) prunes entries older than 30 days.
      final completeDio = Dio(BaseOptions(baseUrl: 'https://example.test'))
        ..httpClientAdapter = _FakeHttpClientAdapter((_) async {
          return _jsonResponse({'hasMore': false, 'nextCursor': 'cur-1'});
        });
      final complete = await SyncPullHandler.runPull(db, completeDio, 'user-1');
      expect(complete.completed, isTrue);
      expect(
        (await db.select(db.readCache).get()).map((r) => r.cacheKey).toSet(),
        {'fresh_entry'},
      );
    },
  );
}
