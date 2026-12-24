import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/database/database_key_storage.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_constants.dart';
import 'package:aldol/core/sync/sync_push_handler.dart';
import 'package:aldol/features/children/presentation/widgets/visit_timeline_card.dart';
import 'package:aldol/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';
import 'package:aldol/shared/models/child_detail.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_guardian_input.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/create_child_request.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/models/wilayah.dart';
import 'package:aldol/shared/providers/visit_providers.dart';
import 'package:aldol/shared/repositories/catalogs_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/facility_repository.dart';
import 'package:aldol/shared/repositories/wilayah_repository.dart';

import '../../helpers/fake_token_storage.dart';

class _OnlineSource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

class _InMemorySecureStorage extends FlutterSecureStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _values.remove(key);
    } else {
      _values[key] = value;
    }
  }
}

class _AlwaysFailAdapter implements HttpClientAdapter {
  int requestCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    throw DioException(
      requestOptions: options,
      type: DioExceptionType.connectionError,
    );
  }

  @override
  void close({bool force = false}) {}
}

class _InFlightCheckAdapter implements HttpClientAdapter {
  _InFlightCheckAdapter(this.db, {this.shouldFail = false});

  final AppDatabase db;
  final bool shouldFail;
  String? observedStatusDuringPost;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final rows = await db.select(db.syncOutbox).get();
    observedStatusDuringPost = rows.isNotEmpty ? rows.first.status : null;

    if (shouldFail) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }

    if (options.path.contains('/sync/pull')) {
      return ResponseBody.fromString(
        jsonEncode({
          'cursor': 'c-1',
          'hasMore': false,
          'resetRequired': false,
          'children': const [],
          'visits': const [],
          'posyanduSchedules': const [],
          'removedChildIds': const [],
        }),
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
        },
      );
    }

    final data = options.data as Map<String, dynamic>;
    final ops = (data['operations'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final results = ops
        .map(
          (op) => <String, dynamic>{
            'operationId': op['operationId'],
            'status': 'applied',
            'serverId': 'srv-1',
            'version': 1,
          },
        )
        .toList();

    return ResponseBody.fromString(
      jsonEncode({'results': results}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _TimeoutCommitVisitsRepository extends VisitsRepository {
  bool savedToOutbox = false;

  @override
  Future<List<Visit>> getVisits({required String childId}) async => [
    Visit(
      id: 'vis-1',
      childId: childId,
      facilityId: 'fac-1',
      recordedById: 'u-1',
      status: VisitStatus.uncommitted,
      active: true,
      visitDate: DateTime(2026, 3, 1),
      recordedAt: DateTime(2026, 3, 1),
      createdAt: DateTime(2026, 3, 1),
      updatedAt: DateTime(2026, 3, 1),
      facility: const VisitFacility(id: 'fac-1', name: 'Posyandu Melati'),
      recordedBy: const VisitUser(id: 'u-1', name: 'Bidan Sari'),
    ),
  ];

  @override
  Future<Visit> commitVisit(String id) async {
    throw const AmbiguousWriteTimeoutException();
  }

  @override
  Future<Visit> saveCommitVisitToOutbox(String id) async {
    savedToOutbox = true;
    return (await getVisits(childId: 'c-1')).first;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Catalogs, Facility, and Wilayah repositories read from Drift when offline',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.cachedVaccines)
          .insert(
            CachedVaccinesCompanion.insert(
              id: 'vac-bcg',
              name: 'BCG',
              rawJson: jsonEncode({
                'id': 'vac-bcg',
                'name': 'BCG',
                'active': true,
                'doses': const [],
              }),
            ),
          );
      await db
          .into(db.cachedReactionTypes)
          .insert(
            CachedReactionTypesCompanion.insert(
              id: 'rx-1',
              name: 'Demam Ringan',
              rawJson: jsonEncode({
                'id': 'rx-1',
                'name': 'Demam Ringan',
                'active': true,
              }),
            ),
          );
      await db
          .into(db.cachedFacilities)
          .insert(
            CachedFacilitiesCompanion.insert(
              id: 'fac-1',
              name: 'Posyandu Melati',
              rawJson: jsonEncode({
                'id': 'fac-1',
                'name': 'Posyandu Melati',
                'type': 'POSYANDU',
                'wilayahId': 'wil-1',
                'active': true,
              }),
            ),
          );
      await db
          .into(db.cachedWilayah)
          .insert(
            CachedWilayahCompanion.insert(
              id: 'wil-1',
              parentId: const Value(null),
              level: const Value('DESA_KELURAHAN'),
              name: 'Kabobona',
              rawJson: jsonEncode({
                'id': 'wil-1',
                'level': 'DESA_KELURAHAN',
                'code': '72.10.12.2011',
                'name': 'Kabobona',
              }),
            ),
          );

      final adapter = _AlwaysFailAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final apiClient = ApiClient(tokenStorage: FakeTokenStorage(), dio: dio);

      final catalogsRepo = CatalogsRepository(
        apiClient: apiClient,
        db: db,
        isEffectivelyOnline: () => false,
      );
      final facilityRepo = FacilityRepository(
        apiClient: apiClient,
        db: db,
        isEffectivelyOnline: () => false,
      );
      final wilayahRepo = WilayahRepository(
        apiClient: apiClient,
        db: db,
        isEffectivelyOnline: () => false,
      );

      final catalogs = await catalogsRepo.getCatalogs();
      final vaccines = await catalogsRepo.getVaccines(search: 'BCG');
      final reactions = await catalogsRepo.getReactionTypes(search: 'Demam');
      final myFacilities = await facilityRepo.getMyFacilities();
      final facilities = await facilityRepo.getFacilities(search: 'Melati');
      final wilayah = await wilayahRepo.getWilayah(
        level: WilayahLevel.desaKelurahan,
      );

      expect(adapter.requestCount, 0);
      expect(catalogs.vaccines.single.name, 'BCG');
      expect(catalogs.reactionTypes.single.name, 'Demam Ringan');
      expect(vaccines.items.single.id, 'vac-bcg');
      expect(reactions.items.single.id, 'rx-1');
      expect(myFacilities.single.name, 'Posyandu Melati');
      expect(facilities.items.single.id, 'fac-1');
      expect(wilayah.items.single.name, 'Kabobona');
    },
  );

  test('SyncPushHandler marks rows in_flight during push and reverts to pending on failure', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            operationId: 'op-1',
            userId: 'u-1',
            type: OutboxOpType.createChild,
            targetClientId: const Value('cli-1'),
            payloadJson: jsonEncode({'name': 'Aisyah'}),
          ),
        );

    final failAdapter = _InFlightCheckAdapter(db, shouldFail: true);
    final failDio = Dio()..httpClientAdapter = failAdapter;

    await expectLater(
      SyncPushHandler.runPush(db, failDio, 'u-1'),
      throwsA(isA<DioException>()),
    );
    expect(failAdapter.observedStatusDuringPost, OutboxStatus.inFlight);

    final afterFail = await db.select(db.syncOutbox).get();
    expect(afterFail.single.status, OutboxStatus.pending);
    expect(afterFail.single.retryCount, 1);
  });

  testWidgets(
    'SyncConflictsScreen displays child name from CreateChildRequest payload key',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final req = CreateChildRequest(
        name: 'Siti Rahma',
        dateOfBirth: DateTime(2025, 1, 10),
        sex: ChildSex.female,
        wilayahId: 'wil-1',
        nik: '7201010101250001',
        guardian: const ChildGuardianInput(
          name: 'Ibu Siti',
          relationshipType: ChildRelationshipType.mother,
        ),
      );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-child-1',
              userId: 'u-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('cli-1'),
              payloadJson: jsonEncode(req.toJson()),
            ),
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            appDatabaseProvider.overrideWithValue(db),
            connectivitySourceProvider.overrideWithValue(_OnlineSource()),
          ],
          child: FTheme(
            data: AppTheme.buildForui(ColorThemeId.sage),
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: SyncConflictsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Register Child · Siti Rahma'), findsOneWidget);
      expect(find.text('NIK: 7201010101250001'), findsOneWidget);
    },
  );

  testWidgets(
    'VisitTimelineCard shows ambiguous timeout dialog and saves commit to outbox',
    (tester) async {
      final repo = _TimeoutCommitVisitsRepository();
      final child = ChildDetail(
        id: 'c-1',
        name: 'Budi',
        dateOfBirth: DateTime(2025, 1, 1),
        sex: ChildSex.male,
        medicalRecordId: 'MR-001',
        active: true,
        wilayah: const ChildWilayahSummary(id: 'w-1', name: 'Kabobona'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [visitsRepositoryProvider.overrideWithValue(repo)],
          child: WidgetsApp(
            color: const Color(0xFFFFFFFF),
            builder: (context, child) => FTheme(
              data: AppTheme.buildForui(ColorThemeId.sage),
              child: FToaster(child: child!),
            ),
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (_, _, _) =>
                  SingleChildScrollView(child: VisitTimelineCard(child: child)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('commit_draft_button_vis-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_commit_draft_button')));
      await tester.pumpAndSettle();

      expect(find.text('Connection Timed Out'), findsOneWidget);
      await tester.tap(find.text('Save to Sync Outbox'));
      await tester.pumpAndSettle();

      expect(repo.savedToOutbox, isTrue);
    },
  );

  test('createEncryptedDatabaseExecutor fires onDatabaseUnreadable and preserves file on corrupted DB', () async {
    final tempDir = await Directory.systemTemp.createTemp('aldol_recreate_');
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final dbFile = File('${tempDir.path}/$encryptedDatabaseFileName');
    await dbFile.writeAsBytes(List<int>.filled(4096, 0xFF));

    final keyStorage = DatabaseKeyStorage(storage: _InMemorySecureStorage());
    await keyStorage.getOrCreateKey();
    Object? reported;
    final executor = createEncryptedDatabaseExecutor(
      keyStorage: keyStorage,
      directoryProvider: () async => tempDir,
      setupSqlCipher: () {},
      onDatabaseUnreadable: (error) => reported = error,
      verifySqlCipher: false,
    );

    final db = AppDatabase(executor);
    addTearDown(() async {
      try {
        await db.close();
      } catch (_) {}
    });
    await expectLater(
      () => db.select(db.syncStates).get(),
      throwsA(isA<LocalDatabaseUnreadableException>()),
    );

    expect(reported, isA<LocalDatabaseUnreadableException>());
    expect(await dbFile.exists(), isTrue);
  });

  test(
    'childrenRepositoryProvider triggers syncNow when enqueuing while online',
    () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      var pushCalled = false;
      final adapter = _InFlightCheckAdapter(db);
      final dio = Dio()
        ..httpClientAdapter = adapter
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              if (options.path.contains('/sync/push')) {
                pushCalled = true;
              }
              handler.next(options);
            },
          ),
        );

      final tokenStorage = FakeTokenStorage();
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: dio),
          ),
          connectivitySourceProvider.overrideWithValue(_OnlineSource()),
          tokenStorageProvider.overrideWithValue(tokenStorage),
        ],
      );
      addTearDown(container.dispose);

      container
          .read(sessionProvider.notifier)
          .setAuthenticated(
            const CurrentUser(
              id: 'u-1',
              name: 'Bidan Sari',
              email: 'sari@example.com',
              role: UserRole.staff,
              status: UserStatus.active,
              facilities: [],
            ),
          );

      await container
          .read(childrenRepositoryProvider)
          .createChild(
            CreateChildRequest(
              name: 'Online Outbox Child',
              dateOfBirth: DateTime(2025, 2, 1),
              sex: ChildSex.male,
              wilayahId: 'w-1',
              guardian: const ChildGuardianInput(
                name: 'Ibu',
                relationshipType: ChildRelationshipType.mother,
              ),
            ),
            forceOutbox: true,
          );

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(pushCalled, isTrue);
    },
  );
}
