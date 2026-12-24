import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/config/app_config.dart';
import 'package:aldol/core/connectivity/connectivity_provider.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_guardian_input.dart';
import 'package:aldol/shared/models/child_registration_result.dart';
import 'package:aldol/shared/models/create_child_request.dart';
import 'package:aldol/shared/models/create_visit_request.dart';
import 'package:aldol/shared/models/update_visit_request.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/models/visit.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/visits_repository.dart';

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearToken() async {}

  @override
  Future<void> clearUserSnapshot() async {}

  @override
  Future<String?> getToken() async => 'tok';

  @override
  Future<CurrentUser?> getUserSnapshot() async => null;

  @override
  Future<bool> hasToken() async => true;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> saveUserSnapshot(CurrentUser user) async {}
}

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }
}

class _TestSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
    CurrentUser(
      id: 'user-1',
      email: 'kader@example.com',
      name: 'Kader',
      role: UserRole.staff,
      status: UserStatus.active,
    ),
    isOfflineSession: false,
  );
}

class _TestConnectivityNotifier extends ConnectivityNotifier {
  _TestConnectivityNotifier({required this.online});
  bool online;

  @override
  ConnectivityState build() =>
      ConnectivityState(isDeviceOnline: online, isManualOffline: !online);

  void setOnline(bool value) {
    online = value;
    state = ConnectivityState(isDeviceOnline: value, isManualOffline: !value);
  }
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _visitJson({
  required String id,
  required String childId,
  String status = 'UNCOMMITTED',
  int version = 1,
}) {
  final now = '2026-04-01T10:00:00.000Z';
  return {
    'id': id,
    'childId': childId,
    'facilityId': 'fac-1',
    'recordedById': 'user-1',
    'status': status,
    'active': true,
    'visitDate': now,
    'recordedAt': now,
    'createdAt': now,
    'updatedAt': now,
    'version': version,
    'facility': {'id': 'fac-1', 'name': 'Posyandu Mawar'},
    'recordedBy': {'id': 'user-1', 'name': 'Kader'},
    'immunizations': const [],
    'kipiReports': const [],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('online-first createVisit, updateVisit, commitVisit call REST and upsert version into Drift', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final adapter = _FakeHttpAdapter((options) async {
      if (options.method == 'POST' &&
          options.path == AppConfig.visitsEndpoint) {
        return _jsonResponse(
          _visitJson(id: 'visit-srv-1', childId: 'child-1', version: 1),
          statusCode: 201,
        );
      }
      if (options.method == 'PATCH' &&
          options.path == AppConfig.visitDetailEndpoint('visit-srv-1')) {
        return _jsonResponse(
          _visitJson(id: 'visit-srv-1', childId: 'child-1', version: 2),
        );
      }
      if (options.method == 'POST' &&
          options.path == AppConfig.visitCommitEndpoint('visit-srv-1')) {
        return _jsonResponse(
          _visitJson(
            id: 'visit-srv-1',
            childId: 'child-1',
            status: 'COMMITTED',
            version: 3,
          ),
        );
      }
      return _jsonResponse({}, statusCode: 404);
    });

    final dio = Dio()..httpClientAdapter = adapter;
    final repo = VisitsRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => true,
      currentUserId: () => 'user-1',
    );

    final created = await repo.createVisit(
      CreateVisitRequest(
        childId: 'child-1',
        facilityId: 'fac-1',
        visitDate: DateTime.utc(2026, 4, 1),
      ),
      idempotencyKey: 'idem-1',
    );
    expect(created.id, 'visit-srv-1');
    expect(created.version, 1);

    final updated = await repo.updateVisit(
      'visit-srv-1',
      const UpdateVisitRequest(temperature: 36.7),
    );
    expect(updated.version, 2);

    final committed = await repo.commitVisit('visit-srv-1');
    expect(committed.version, 3);
    expect(committed.status, VisitStatus.committed);

    final row = await (db.select(
      db.cachedVisits,
    )..where((t) => t.serverId.equals('visit-srv-1'))).getSingle();
    expect(row.version, 3);
    expect(row.status, 'COMMITTED');
    expect(await db.getPendingOutboxCount(), 0);
  });

  test('mid-flight receiveTimeout prompts Staff explicitly without duplicating Visits, and saveCreateVisitToOutbox queues it', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final adapter = _FakeHttpAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
    });

    final dio = Dio()..httpClientAdapter = adapter;
    final repo = VisitsRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => true,
      currentUserId: () => 'user-1',
    );

    final req = CreateVisitRequest(
      childId: 'child-1',
      facilityId: 'fac-1',
      visitDate: DateTime.utc(2026, 4, 1),
    );

    await expectLater(
      repo.createVisit(req, idempotencyKey: 'idem-timeout'),
      throwsA(
        isA<AppException>().having(
          (e) => e.code,
          'code',
          AppErrorCode.networkError,
        ),
      ),
    );

    // Nothing silently queued or duplicated.
    expect(await db.getPendingOutboxCount(), 0);
    expect(await db.select(db.cachedVisits).get(), isEmpty);

    // Staff explicitly chooses Save to Outbox.
    final queued = await repo.saveCreateVisitToOutbox(
      req,
      idempotencyKey: 'idem-timeout',
    );
    expect(queued.clientId, isNotNull);
    expect(await db.getPendingOutboxCount(), 1);
    final outboxRows = await db.select(db.syncOutbox).get();
    expect(outboxRows.single.operationId, 'idem-timeout');
  });

  test('end-to-end offline chain: create_child -> create_visit -> update_visit -> commit_visit with KIPI chaining & reconciliation', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final connectivity = _TestConnectivityNotifier(online: false);

    final adapter = _FakeHttpAdapter((options) async {
      if (options.method == 'POST' &&
          options.path == AppConfig.syncPushEndpoint) {
        final body = options.data as Map<String, dynamic>;
        final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
        final results = ops.map((op) {
          final type = op['type'] as String;
          final opId = op['operationId'] as String;
          expect(op.containsKey('payload'), isFalse);
          if (type == 'create_child') {
            expect(op['name'], 'Bayi Offline');
            return {
              'operationId': opId,
              'status': 'applied',
              'serverId': 'child-srv-1',
              'medicalRecordId': 'KMS-100',
              'version': 1,
            };
          }
          if (type == 'create_visit') {
            expect(opId, 'idem-offline-visit');
            expect(op['facilityId'], 'fac-1');
            expect(op['childId'] ?? op['childClientId'], isNotNull);
            final imms = (op['immunizations'] as List)
                .cast<Map<String, dynamic>>();
            final immClientId = imms.first['clientId'] as String;
            return {
              'operationId': opId,
              'status': 'duplicate',
              'serverId': 'visit-srv-1',
              'version': 1,
              'immunizationIdMap': {immClientId: 'imm-srv-1'},
            };
          }
          if (type == 'update_visit') {
            return {
              'operationId': opId,
              'status': 'applied',
              'serverId': 'visit-srv-1',
              'version': 2,
            };
          }
          if (type == 'commit_visit') {
            return {
              'operationId': opId,
              'status': 'duplicate',
              'serverId': 'visit-srv-1',
              'version': 3,
            };
          }
          return {'operationId': opId, 'status': 'applied'};
        }).toList();
        return _jsonResponse({'results': results});
      }
      if (options.method == 'GET' &&
          options.path == AppConfig.syncPullEndpoint) {
        return _jsonResponse({
          'cursor': 'cursor-1',
          'hasMore': false,
          'changes': const [],
        });
      }
      return _jsonResponse({}, statusCode: 404);
    });

    final dio = Dio()..httpClientAdapter = adapter;
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        apiClientProvider.overrideWithValue(
          ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
        ),
        sessionProvider.overrideWith(() => _TestSessionNotifier()),
        connectivityProvider.overrideWith(() => connectivity),
      ],
    );
    addTearDown(container.dispose);

    final childrenRepo = container.read(childrenRepositoryProvider);
    final visitsRepo = container.read(visitsRepositoryProvider);

    // 1. Offline Provisional Child
    final childResult = await childrenRepo.createChild(
      CreateChildRequest(
        name: 'Bayi Offline',
        dateOfBirth: DateTime.utc(2025, 1, 1),
        sex: ChildSex.female,
        wilayahId: 'wil-1',
        guardian: const ChildGuardianInput(
          name: 'Ibu',
          relationshipType: ChildRelationshipType.mother,
          phone: '0812',
        ),
      ),
    );
    final child = (childResult as ChildRegistrationSuccess).child;
    expect(child.isProvisional, isTrue);

    // 2. Offline Visit with Immunization + KIPI chaining via immunizationClientId
    const immClientId = 'imm-client-1';
    final createdVisit = await visitsRepo.createVisit(
      CreateVisitRequest(
        childId: child.id,
        facilityId: 'fac-1',
        visitDate: DateTime.utc(2026, 4, 1),
        immunizations: const [
          CreateImmunizationRecordInput(
            vaccineId: 'vac-1',
            doseNumber: 1,
            clientId: immClientId,
          ),
        ],
        kipiReports: const [
          CreateKipiReportRecordInput(
            reactionTypeId: 'react-1',
            immunizationClientId: immClientId,
            notes: 'Mild fever',
          ),
        ],
      ),
      idempotencyKey: 'idem-offline-visit',
    );
    expect(createdVisit.clientId, isNotNull);

    // 3. Offline Edit Visit
    await visitsRepo.updateVisit(
      createdVisit.id,
      const UpdateVisitRequest(temperature: 37.2),
    );

    // 4. Offline Commit Visit
    await visitsRepo.commitVisit(createdVisit.id);

    final outboxRows = await (db.select(
      db.syncOutbox,
    )..orderBy([(t) => drift.OrderingTerm.asc(t.seq)])).get();
    expect(outboxRows.map((e) => e.type).toList(), [
      'create_child',
      'create_visit',
      'update_visit',
      'commit_visit',
    ]);
    expect(
      jsonDecode(outboxRows[1].payloadJson)['childClientId'],
      child.clientId,
    );

    // 5. Come back online and sync
    connectivity.setOnline(true);
    await container.read(syncEngineProvider.notifier).syncNow();

    expect(await db.getPendingOutboxCount(), 0);

    final reconciledVisit = await (db.select(
      db.cachedVisits,
    )..where((t) => t.serverId.equals('visit-srv-1'))).getSingle();
    expect(reconciledVisit.version, 3);
    expect(reconciledVisit.status, 'COMMITTED');

    final parsedVisit = Visit.fromJson(
      jsonDecode(reconciledVisit.rawJson) as Map<String, dynamic>,
    );
    expect(parsedVisit.immunizations.first.id, 'imm-srv-1');
    expect(parsedVisit.kipiReports.first.immunizationRecordId, 'imm-srv-1');
  });

  test('offline LUAR walk-in KMS card queues create_visit with childMedicalRecordId', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final repo = VisitsRepository(
      apiClient: ApiClient(dio: Dio(), tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => false,
      currentUserId: () => 'user-1',
    );

    final visit = await repo.createVisit(
      CreateVisitRequest(
        childMedicalRecordId: 'KMS-LUAR-999',
        facilityId: 'fac-1',
        visitDate: DateTime.utc(2026, 4, 1),
      ),
      idempotencyKey: 'idem-walkin',
    );

    expect(visit.clientId, isNotNull);
    final outbox = await db.select(db.syncOutbox).getSingle();
    expect(outbox.type, 'create_visit');
    final payload = jsonDecode(outbox.payloadJson) as Map<String, dynamic>;
    expect(payload['childMedicalRecordId'], 'KMS-LUAR-999');
  });
}
