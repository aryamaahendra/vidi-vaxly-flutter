import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/config/app_config.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_guardian_input.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/child_registration_result.dart';
import 'package:aldol/shared/models/create_child_request.dart';
import 'package:aldol/shared/models/update_child_request.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/widgets/child_card.dart';

class _FakeConnectivitySource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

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

class _FakeSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
    CurrentUser(
      id: 'user-1',
      email: 'staff@aldol.local',
      name: 'Staff Satu',
      role: UserRole.staff,
      status: UserStatus.active,
    ),
  );
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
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

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  CreateChildRequest sampleCreateRequest() => CreateChildRequest(
    name: 'Budi Santoso',
    dateOfBirth: DateTime(2024, 5, 1),
    sex: ChildSex.male,
    wilayahId: 'wil-1',
    guardian: const ChildGuardianInput(
      name: 'Siti Aminah',
      relationshipType: ChildRelationshipType.mother,
      nik: '3201010101010001',
    ),
  );

  test('online-first createChild calls REST directly and upserts version into Drift', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      expect(options.path, AppConfig.childrenEndpoint);
      expect(options.method, 'POST');
      return _jsonResponse({
        'id': 'srv-child-1',
        'name': 'Budi Santoso',
        'dateOfBirth': '2024-05-01T00:00:00.000',
        'sex': ChildSex.male.toWire(),
        'medicalRecordId': 'IMN-2026-00001',
        'active': true,
        'wilayah': {'id': 'wil-1', 'name': 'Desa Melati'},
        'version': 3,
      });
    });

    final repo = ChildrenRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => true,
      currentUserId: () => 'user-1',
    );

    final result = await repo.createChild(sampleCreateRequest());
    expect(result, isA<ChildRegistrationSuccess>());
    final child = (result as ChildRegistrationSuccess).child;
    expect(child.id, 'srv-child-1');
    expect(child.version, 3);
    expect(child.isProvisional, isFalse);

    final cached = await db.select(db.cachedChildren).get();
    expect(cached, hasLength(1));
    expect(cached.first.serverId, 'srv-child-1');
    expect(cached.first.version, 3);
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test('pre-send connectionError falls back to Drift + Sync Outbox with UUIDv4 operationId', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    });

    final repo = ChildrenRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => true,
      currentUserId: () => 'user-1',
    );

    final result = await repo.createChild(sampleCreateRequest());
    expect(result, isA<ChildRegistrationSuccess>());
    final child = (result as ChildRegistrationSuccess).child;
    expect(child.isProvisional, isTrue);
    expect(child.clientId, isNotNull);

    final outbox = await db.select(db.syncOutbox).get();
    expect(outbox, hasLength(1));
    expect(outbox.first.type, 'create_child');
    expect(outbox.first.targetClientId, child.clientId);
    expect(outbox.first.operationId.length, 36);
  });

  test('mid-flight receiveTimeout throws AmbiguousWriteTimeoutException without silent duplicate', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.receiveTimeout,
      );
    });

    final repo = ChildrenRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => true,
      currentUserId: () => 'user-1',
    );

    await expectLater(
      () => repo.createChild(sampleCreateRequest()),
      throwsA(isA<AmbiguousWriteTimeoutException>()),
    );
    expect(await db.select(db.syncOutbox).get(), isEmpty);
  });

  test('SyncEngine push promotes Provisional Child on duplicate/applied and retries 5xx with backoff keeping operationId', () async {
    var pushCalls = 0;
    String? firstOpId;
    String? secondOpId;

    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      if (options.path == AppConfig.syncPushEndpoint) {
        pushCalls++;
        final ops =
            (options.data as Map<String, dynamic>)['operations']
                as List<dynamic>;
        final op = ops.first as Map<String, dynamic>;
        if (pushCalls == 1) {
          firstOpId = op['operationId'] as String;
          return _jsonResponse({'error': 'server error'}, status: 503);
        }
        secondOpId = op['operationId'] as String;
        return _jsonResponse({
          'results': [
            {
              'operationId': op['operationId'],
              'status': 'duplicate',
              'serverId': 'srv-promoted-1',
              'medicalRecordId': 'IMN-2026-00099',
              'version': 2,
            },
          ],
        });
      }
      // sync/pull
      return _jsonResponse({
        'hasMore': false,
        'nextCursor': 'cur-1',
        'children': [],
      });
    });

    final repo = ChildrenRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => false,
      currentUserId: () => 'user-1',
    );

    final reg = await repo.createChild(sampleCreateRequest());
    final provisional = (reg as ChildRegistrationSuccess).child;
    expect(provisional.isProvisional, isTrue);

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        apiClientProvider.overrideWithValue(
          ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
        ),
        connectivitySourceProvider.overrideWithValue(_FakeConnectivitySource()),
        tokenStorageProvider.overrideWithValue(_FakeTokenStorage()),
        sessionProvider.overrideWith(() => _FakeSessionNotifier()),
      ],
    );
    addTearDown(container.dispose);

    // Boot session so SyncEngine sees SessionAuthenticated.
    container.read(sessionProvider);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // First push hits 503 -> schedules backoff, preserves operationId.
    await container.read(syncEngineProvider.notifier).syncNow();
    final after503 = await db.select(db.syncOutbox).get();
    expect(after503, hasLength(1));
    expect(after503.first.retryCount, 1);
    expect(after503.first.nextRetryAt, isNotNull);

    // Clear nextRetryAt to simulate backoff elapsed and push again.
    await db
        .update(db.syncOutbox)
        .write(const SyncOutboxCompanion(nextRetryAt: drift.Value(null)));
    await container.read(syncEngineProvider.notifier).syncNow();

    expect(firstOpId, isNotNull);
    expect(secondOpId, firstOpId);
    expect(await db.select(db.syncOutbox).get(), isEmpty);

    final promoted = await db.select(db.cachedChildren).getSingle();
    expect(promoted.serverId, 'srv-promoted-1');
    expect(promoted.medicalRecordId, 'IMN-2026-00099');
    expect(promoted.version, 2);
    expect(promoted.isProvisional, isFalse);
  });

  test('updateChild queues to Sync Outbox when child already has pending outbox item', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost'));
    dio.httpClientAdapter = _StubAdapter((options) async {
      fail('Should not call REST when child has pending outbox item');
    });

    final repo = ChildrenRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => false,
      currentUserId: () => 'user-1',
    );

    final reg = await repo.createChild(sampleCreateRequest());
    final provisional = (reg as ChildRegistrationSuccess).child;

    final onlineRepo = ChildrenRepository(
      apiClient: ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
      db: db,
      isEffectivelyOnline: () => true,
      currentUserId: () => 'user-1',
    );
    final result = await onlineRepo.updateChild(
      provisional.id,
      const UpdateChildRequest(name: 'Budi Updated'),
    );
    expect(result.child.name, 'Budi Updated');
    expect(result.queuedOffline, isTrue);
    final outbox = await db.select(db.syncOutbox).get();
    expect(outbox, hasLength(2));
    expect(outbox.last.type, 'update_child');
  });

  testWidgets('ChildCard displays Provisional · Pending Sync badge', (
    tester,
  ) async {
    final child = ChildListItem(
      id: 'cli-1',
      name: 'Bayi Baru',
      medicalRecordId: '',
      dateOfBirth: DateTime(2025, 1, 1),
      sex: ChildSex.female,
      wilayah: const ChildWilayahSummary(id: 'w1', name: 'Melati'),
      isProvisional: true,
      clientId: 'cli-1',
    );

    await tester.pumpWidget(
      FTheme(
        data: AppTheme.buildForui(const AppearanceState().colorTheme),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ChildCard(child: child, onTap: () {}),
        ),
      ),
    );

    expect(find.text('Provisional · Pending Sync'), findsOneWidget);
  });
}
