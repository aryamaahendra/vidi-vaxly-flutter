import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/core/sync/offline_read_helper.dart';
import 'package:my_app/core/sync/sync_constants.dart';
import 'package:my_app/shared/models/child_detail.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_guardian_input.dart';
import 'package:my_app/shared/models/create_child_request.dart';
import 'package:my_app/shared/models/create_visit_request.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/update_child_request.dart';
import 'package:my_app/shared/models/update_visit_request.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/models/visit.dart';
import 'package:my_app/shared/repositories/children_local_store.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';
import 'package:my_app/shared/repositories/posyandu_schedules_repository.dart';
import 'package:my_app/shared/repositories/visits_local_store.dart';
import 'package:my_app/shared/repositories/visits_repository.dart';

import '../../helpers/fake_token_storage.dart';

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);
}

ResponseBody _jsonResponse(dynamic body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Map<String, dynamic> _childJson({
  required String id,
  String? clientId,
  String name = 'Ayu Putri',
  String medicalRecordId = 'IMN-2026-0001',
  String wilayahId = 'wil_1',
}) => {
  'id': id,
  'clientId': ?clientId,
  'name': name,
  'dateOfBirth': '2025-01-15T00:00:00.000Z',
  'sex': 'FEMALE',
  'medicalRecordId': medicalRecordId,
  'active': true,
  'wilayah': {'id': wilayahId, 'name': 'Desa Kabobona'},
  'version': 1,
  'isProvisional': false,
  'guardians': const <Map<String, dynamic>>[],
};

Map<String, dynamic> _visitJson({
  required String id,
  String? clientId,
  required String childId,
  String facilityId = 'fac_1',
  required String visitDate,
  String status = 'UNCOMMITTED',
  double? temperature,
  int version = 1,
}) => {
  'id': id,
  'clientId': ?clientId,
  'childId': childId,
  'facilityId': facilityId,
  'recordedById': 'user_1',
  'status': status,
  'active': true,
  'visitDate': visitDate,
  'recordedAt': visitDate,
  'createdAt': visitDate,
  'updatedAt': visitDate,
  'temperature': ?temperature,
  'isDateEstimated': false,
  'facility': {'id': facilityId, 'name': 'Posyandu Melati'},
  'recordedBy': {'id': 'user_1', 'name': 'Bidan Sari'},
  'immunizations': const <Map<String, dynamic>>[],
  'kipiReports': const <Map<String, dynamic>>[],
  'version': version,
};

void main() {
  late AppDatabase db;
  late Dio dio;
  late ApiClient apiClient;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    apiClient = ApiClient(dio: dio, tokenStorage: FakeTokenStorage());
  });

  tearDown(() async {
    await db.close();
  });

  group('Upsert promoted records & duplicate cleanup', () {
    test('upsertChild updates promoted offline record without UNIQUE(server_id) crash', () async {
      final store = ChildrenLocalStore(db);

      // Insert provisional row (localId = clientId = 'c_1', serverId = null).
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'c_1',
              clientId: const drift.Value('c_1'),
              fullName: 'Provisional Child',
              isProvisional: const drift.Value(true),
              rawJson: jsonEncode(_childJson(id: 'c_1', clientId: 'c_1')),
            ),
          );

      // Promote via upsertChild with serverId='s_1', clientId='c_1'.
      await store.upsertChild(
        ChildDetail.fromJson(
          _childJson(id: 's_1', clientId: 'c_1', name: 'Promoted Child'),
        ),
      );

      // Update again when caller/server omits clientId.
      await store.upsertChild(
        ChildDetail.fromJson(_childJson(id: 's_1', name: 'Promoted Child v2')),
      );

      final rows = await db.select(db.cachedChildren).get();
      expect(rows.length, 1);
      expect(rows.single.localId, 'c_1');
      expect(rows.single.serverId, 's_1');
      expect(rows.single.clientId, 'c_1');
      expect(rows.single.fullName, 'Promoted Child v2');
    });

    test('upsertVisit updates promoted offline record without UNIQUE(server_id) crash', () async {
      final store = VisitsLocalStore(db);

      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'vc_1',
              clientId: const drift.Value('vc_1'),
              childServerId: const drift.Value('s_1'),
              visitDate: const drift.Value('2026-01-10T00:00:00.000Z'),
              rawJson: jsonEncode(
                _visitJson(
                  id: 'vc_1',
                  clientId: 'vc_1',
                  childId: 's_1',
                  visitDate: '2026-01-10T00:00:00.000Z',
                ),
              ),
            ),
          );

      await store.upsertVisit(
        Visit.fromJson(
          _visitJson(
            id: 'vs_1',
            clientId: 'vc_1',
            childId: 's_1',
            visitDate: '2026-01-10T00:00:00.000Z',
            temperature: 36.6,
          ),
        ),
      );

      await store.upsertVisit(
        Visit.fromJson(
          _visitJson(
            id: 'vs_1',
            childId: 's_1',
            visitDate: '2026-01-10T00:00:00.000Z',
            temperature: 37.1,
          ),
        ),
      );

      final rows = await db.select(db.cachedVisits).get();
      expect(rows.length, 1);
      expect(rows.single.localId, 'vc_1');
      expect(rows.single.serverId, 'vs_1');
      expect(rows.single.clientId, 'vc_1');
    });
  });

  group(
    'ChildrenRepository ID resolution, guarded write-through & sendTimeout',
    () {
      test('getChild serves local when provisional or pending outbox, and resolves clientId->serverId when promoted', () async {
        final requestedPaths = <String>[];
        dio.httpClientAdapter = _StubAdapter((options) async {
          requestedPaths.add(options.path);
          return _jsonResponse(
            _childJson(id: 'child_srv_1', name: 'Server Name'),
          );
        });

        final repo = ChildrenRepository(
          apiClient: apiClient,
          db: db,
          isEffectivelyOnline: () => true,
        );

        // 1. Provisional child -> does not hit server.
        await db
            .into(db.cachedChildren)
            .insert(
              CachedChildrenCompanion.insert(
                localId: 'child_cli_1',
                clientId: const drift.Value('child_cli_1'),
                fullName: 'Local Provisional',
                isProvisional: const drift.Value(true),
                rawJson: jsonEncode(
                  _childJson(
                    id: 'child_cli_1',
                    clientId: 'child_cli_1',
                    name: 'Local Provisional',
                  ),
                ),
              ),
            );
        final provisional = await repo.getChild('child_cli_1');
        expect(provisional.name, 'Local Provisional');
        expect(requestedPaths, isEmpty);

        // 2. Promoted child -> caller still passes clientId, repo queries serverId.
        await (db.update(
          db.cachedChildren,
        )..where((t) => t.localId.equals('child_cli_1'))).write(
          const CachedChildrenCompanion(
            serverId: drift.Value('child_srv_1'),
            isProvisional: drift.Value(false),
          ),
        );

        final promoted = await repo.getChild('child_cli_1');
        expect(requestedPaths, [AppConfig.childDetailEndpoint('child_srv_1')]);
        expect(promoted.name, 'Server Name');

        // Verify write-through updated local cache.
        final cached = await ChildrenLocalStore(db).getChild('child_cli_1');
        expect(cached.name, 'Server Name');
      });

      test('createChild and updateChild throw AmbiguousWriteTimeoutException on sendTimeout', () async {
        dio.httpClientAdapter = _StubAdapter((options) async {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.sendTimeout,
          );
        });

        final repo = ChildrenRepository(
          apiClient: apiClient,
          db: db,
          isEffectivelyOnline: () => true,
        );

        await expectLater(
          () => repo.createChild(
            CreateChildRequest(
              name: 'Test Child',
              dateOfBirth: DateTime.utc(2025, 1, 1),
              sex: ChildSex.male,
              wilayahId: 'wil_1',
              guardian: const ChildGuardianInput(
                name: 'Ibu',
                relationshipType: ChildRelationshipType.mother,
              ),
            ),
          ),
          throwsA(isA<AmbiguousWriteTimeoutException>()),
        );

        await expectLater(
          () => repo.updateChild(
            'child_srv_1',
            const UpdateChildRequest(name: 'Updated'),
          ),
          throwsA(isA<AmbiguousWriteTimeoutException>()),
        );
      });
    },
  );

  group('ChildrenLocalStore offline filtering & deterministic ordering', () {
    test('filters by facilityId, wilayahId, guardianProfileId, immunizationStatus and sorts by name', () async {
      final store = ChildrenLocalStore(db);

      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'c_z',
              serverId: const drift.Value('c_z'),
              fullName: 'Zara',
              wilayahId: const drift.Value('wil_1'),
              rawJson: jsonEncode({
                ..._childJson(id: 'c_z', name: 'Zara', wilayahId: 'wil_1'),
                'facilityId': 'fac_1',
                'guardians': [
                  {
                    'id': 'g_1',
                    'name': 'Ibu Zara',
                    'relationshipType': 'MOTHER',
                  },
                ],
                'immunizationStatus': {
                  'childId': 'c_z',
                  'childOverallStatus': 'OVERDUE',
                },
              }),
            ),
          );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'c_a',
              serverId: const drift.Value('c_a'),
              fullName: 'Anisa',
              wilayahId: const drift.Value('wil_1'),
              rawJson: jsonEncode({
                ..._childJson(id: 'c_a', name: 'Anisa', wilayahId: 'wil_1'),
                'facilityId': 'fac_1',
                'guardians': [
                  {
                    'id': 'g_1',
                    'name': 'Ibu Anisa',
                    'relationshipType': 'MOTHER',
                  },
                ],
              }),
            ),
          );
      await upsertReadCache(
        db,
        cacheKey: 'immunization_status_c_a',
        payload: {
          'childId': 'c_a',
          'childOverallStatus': 'OVERDUE',
          'vaccines': const [],
          'overdueDoses': const [],
          'nextDueDoses': const [],
        },
      );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'c_other',
              serverId: const drift.Value('c_other'),
              fullName: 'Budi',
              wilayahId: const drift.Value('wil_2'),
              rawJson: jsonEncode({
                ..._childJson(id: 'c_other', name: 'Budi', wilayahId: 'wil_2'),
                'facilityId': 'fac_2',
                'immunizationStatus': {
                  'childId': 'c_other',
                  'childOverallStatus': 'UP_TO_DATE',
                },
              }),
            ),
          );

      final res = await store.getChildren(
        page: 1,
        pageSize: 15,
        facilityId: 'fac_1',
        wilayahId: 'wil_1',
        guardianProfileId: 'g_1',
        immunizationStatus: ChildOverallStatus.overdue,
      );
      expect(res.items.map((e) => e.name).toList(), ['Anisa', 'Zara']);
    });
  });

  group('VisitsRepository & VisitsLocalStore offline parity', () {
    test('getVisits resolves clientId->serverId, merges local pending/provisional, and orders by visitDate desc', () async {
      final requestedChildIds = <String?>[];
      dio.httpClientAdapter = _StubAdapter((options) async {
        requestedChildIds.add(options.queryParameters['childId'] as String?);
        return _jsonResponse([
          _visitJson(
            id: 'v_srv_old',
            childId: 'child_srv_1',
            visitDate: '2026-01-01T00:00:00.000Z',
            temperature: 36.2,
          ),
          _visitJson(
            id: 'v_srv_edited',
            childId: 'child_srv_1',
            visitDate: '2026-01-15T00:00:00.000Z',
            temperature: 36.5,
          ),
        ]);
      });

      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'child_cli_1',
              serverId: const drift.Value('child_srv_1'),
              clientId: const drift.Value('child_cli_1'),
              fullName: 'Ayu',
              rawJson: jsonEncode(
                _childJson(id: 'child_srv_1', clientId: 'child_cli_1'),
              ),
            ),
          );

      // Local edited version of v_srv_edited with a pending outbox op.
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'v_srv_edited',
              serverId: const drift.Value('v_srv_edited'),
              childServerId: const drift.Value('child_srv_1'),
              visitDate: const drift.Value('2026-01-15T00:00:00.000Z'),
              rawJson: jsonEncode(
                _visitJson(
                  id: 'v_srv_edited',
                  childId: 'child_srv_1',
                  visitDate: '2026-01-15T00:00:00.000Z',
                  temperature: 38.4,
                ),
              ),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op_1',
              userId: 'user_1',
              type: OutboxOpType.updateVisit,
              targetServerId: const drift.Value('v_srv_edited'),
              payloadJson: jsonEncode({'temperature': 38.4}),
            ),
          );

      // Local provisional visit created offline.
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'v_prov_new',
              clientId: const drift.Value('v_prov_new'),
              childServerId: const drift.Value('child_srv_1'),
              visitDate: const drift.Value('2026-02-01T00:00:00.000Z'),
              rawJson: jsonEncode(
                _visitJson(
                  id: 'v_prov_new',
                  clientId: 'v_prov_new',
                  childId: 'child_srv_1',
                  visitDate: '2026-02-01T00:00:00.000Z',
                ),
              ),
            ),
          );

      final repo = VisitsRepository(
        apiClient: apiClient,
        db: db,
        isEffectivelyOnline: () => true,
      );
      final visits = await repo.getVisits(childId: 'child_cli_1');

      expect(requestedChildIds, ['child_srv_1']);
      expect(visits.map((v) => v.id).toList(), [
        'v_prov_new',
        'v_srv_edited',
        'v_srv_old',
      ]);
      // Local pending version won over server version.
      expect(visits[1].temperature, 38.4);
    });

    test('enqueueUpdateVisit applies optimistic fields and handles existing == null', () async {
      final store = VisitsLocalStore(db);

      // 1. existing == null with NO create_visit in outbox -> targetServerId = id
      await store.enqueueUpdateVisit(
        'v_srv_1',
        const UpdateVisitRequest(temperature: 37.5),
        userId: 'user_1',
      );
      final outbox1 = await (db.select(
        db.syncOutbox,
      )..where((t) => t.targetServerId.equals('v_srv_1'))).getSingle();
      expect(outbox1.targetClientId, isNull);

      // 2. existing == null WITH create_visit in outbox -> targetClientId = id
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op_create_v',
              userId: 'user_1',
              type: OutboxOpType.createVisit,
              targetClientId: const drift.Value('v_cli_1'),
              payloadJson: jsonEncode({'facilityId': 'fac_1'}),
            ),
          );
      await store.enqueueCommitVisit('v_cli_1', userId: 'user_1');
      final commitOp =
          await (db.select(db.syncOutbox)..where(
                (t) =>
                    t.type.equals(OutboxOpType.commitVisit) &
                    t.targetClientId.equals('v_cli_1'),
              ))
              .getSingle();
      expect(commitOp.targetServerId, isNull);

      // 3. Optimistic fields on existing cached visit
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'v_draft',
              serverId: const drift.Value('v_draft'),
              childServerId: const drift.Value('c_1'),
              visitDate: const drift.Value('2026-01-10T00:00:00.000Z'),
              rawJson: jsonEncode({
                ..._visitJson(
                  id: 'v_draft',
                  childId: 'c_1',
                  visitDate: '2026-01-10T00:00:00.000Z',
                  temperature: 36.8,
                ),
                'growthMeasurement': {
                  'id': 'gm_1',
                  'visitId': 'v_draft',
                  'measuredAt': '2026-01-10T00:00:00.000Z',
                  'createdAt': '2026-01-10T00:00:00.000Z',
                  'updatedAt': '2026-01-10T00:00:00.000Z',
                  'weightKg': 7.5,
                  'heightCm': 68.0,
                },
              }),
            ),
          );
      final existing = await store.findCachedVisitRow('v_draft');
      final updated = await store.enqueueUpdateVisit(
        'v_draft',
        const UpdateVisitRequest(
          clearTemperature: true,
          clearGrowthMeasurement: true,
          immunizations: [
            CreateImmunizationRecordInput(vaccineId: 'vac_bcg', doseNumber: 1),
          ],
          kipiReports: [
            CreateKipiReportRecordInput(
              reactionTypeId: 'rx_1',
              immunizationRecordId: 'imm_1',
            ),
          ],
        ),
        userId: 'user_1',
        existing: existing,
      );

      expect(updated.temperature, isNull);
      expect(updated.growthMeasurement, isNull);
      expect(updated.immunizations.length, 1);
      expect(updated.immunizations.first.id, isNotEmpty);
      expect(updated.kipiReports.length, 1);
    });

    test('hasPendingOutboxForChild and hasPendingOutboxForVisit include all 5 non-terminal statuses', () async {
      final store = VisitsLocalStore(db);
      for (final status in OutboxStatus.activeStatuses) {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op_c_$status',
                userId: 'user_1',
                type: OutboxOpType.updateChild,
                targetServerId: drift.Value('child_$status'),
                status: drift.Value(status),
                payloadJson: '{}',
              ),
            );
        expect(await hasPendingOutboxForChild(db, 'child_$status'), isTrue);

        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op_v_$status',
                userId: 'user_1',
                type: OutboxOpType.updateVisit,
                targetServerId: drift.Value('visit_$status'),
                status: drift.Value(status),
                payloadJson: '{}',
              ),
            );
        expect(await store.hasPendingOutboxForVisit('visit_$status'), isTrue);
      }
    });
  });

  group(
    'PosyanduSchedulesRepository, FacilityRepository, OverdueRepository',
    () {
      test('PosyanduSchedulesRepository handles status=ALL + search offline and caches schedule detail', () async {
        await db
            .into(db.cachedPosyanduSchedules)
            .insert(
              CachedPosyanduSchedulesCompanion.insert(
                id: 'sch_1',
                facilityId: const drift.Value('fac_1'),
                status: const drift.Value('TODAY'),
                rawJson: jsonEncode({
                  'id': 'sch_1',
                  'facilityId': 'fac_1',
                  'facilityName': 'Posyandu Melati',
                  'wilayahName': 'Kabobona',
                  'scheduledDate': '2026-11-06T00:00:00.000Z',
                  'startTime': '08:00',
                  'status': 'TODAY',
                }),
              ),
            );
        await db
            .into(db.cachedPosyanduSchedules)
            .insert(
              CachedPosyanduSchedulesCompanion.insert(
                id: 'sch_2',
                facilityId: const drift.Value('fac_2'),
                status: const drift.Value('UPCOMING'),
                rawJson: jsonEncode({
                  'id': 'sch_2',
                  'facilityId': 'fac_2',
                  'facilityName': 'Posyandu Mawar',
                  'wilayahName': 'Dolo',
                  'scheduledDate': '2026-11-10T00:00:00.000Z',
                  'startTime': '09:00',
                  'status': 'UPCOMING',
                }),
              ),
            );

        var online = false;
        dio.httpClientAdapter = _StubAdapter((options) async {
          return _jsonResponse({
            'id': 'sch_1',
            'facilityId': 'fac_1',
            'facilityName': 'Posyandu Melati',
            'scheduledDate': '2026-11-06T00:00:00.000Z',
            'startTime': '08:00',
            'status': 'TODAY',
            'eligibleChildren': [
              {
                'childId': 'c_1',
                'childName': 'Ayu',
                'medicalRecordId': 'IMN-1',
                'dateOfBirth': '2025-01-01T00:00:00.000Z',
                'sex': 'FEMALE',
                'suggestedDoses': const [],
              },
            ],
            'staffConflicts': [
              {'staffId': 'st_1', 'staffName': 'Bidan Sari', 'reason': 'Leave'},
            ],
            'vaccineSummary': [
              {'vaccineId': 'vac_1', 'vaccineName': 'BCG', 'neededDoses': 3},
            ],
          });
        });

        final repo = PosyanduSchedulesRepository(
          apiClient: apiClient,
          db: db,
          isEffectivelyOnline: () => online,
        );

        final allOffline = await repo.getSchedules(
          status: PosyanduScheduleQueryStatus.all,
        );
        expect(allOffline.items.length, 2);

        final searchedOffline = await repo.getSchedules(
          status: PosyanduScheduleQueryStatus.all,
          search: 'Melati',
        );
        expect(searchedOffline.items.map((e) => e.id).toList(), ['sch_1']);

        // Fetch detail online, then read offline from detail cache.
        online = true;
        await repo.getSchedule('sch_1');

        online = false;
        final cachedDetail = await repo.getSchedule('sch_1');
        expect(cachedDetail.eligibleChildren.length, 1);
        expect(cachedDetail.staffConflicts.length, 1);
        expect(cachedDetail.vaccineSummary.length, 1);
      });

      test('FacilityRepository.getMyFacilities filters offline facilities to assigned IDs', () async {
        await db
            .into(db.cachedFacilities)
            .insert(
              CachedFacilitiesCompanion.insert(
                id: 'fac_1',
                name: 'Posyandu Melati',
                rawJson: jsonEncode({
                  'id': 'fac_1',
                  'name': 'Posyandu Melati',
                  'type': 'POSYANDU',
                  'active': true,
                }),
              ),
            );
        await db
            .into(db.cachedFacilities)
            .insert(
              CachedFacilitiesCompanion.insert(
                id: 'fac_2',
                name: 'Posyandu Mawar',
                rawJson: jsonEncode({
                  'id': 'fac_2',
                  'name': 'Posyandu Mawar',
                  'type': 'POSYANDU',
                  'active': true,
                }),
              ),
            );

        final repo = FacilityRepository(
          apiClient: apiClient,
          db: db,
          isEffectivelyOnline: () => false,
          assignedFacilityIds: () => const {'fac_1'},
        );

        final mine = await repo.getMyFacilities();
        expect(mine.map((f) => f.id).toList(), ['fac_1']);
        expect(mine.first.type, FacilityType.posyandu);
      });

      test('OverdueRepository uses normalized query-keyed cache keys so preview does not overwrite roster', () async {
        var online = true;
        dio.httpClientAdapter = _StubAdapter((options) async {
          final pageSize = options.queryParameters['pageSize'] as int;
          return _jsonResponse({
            'items': const [],
            'total': pageSize == 5 ? 5 : 42,
            'page': 1,
            'pageSize': pageSize,
            'totalPages': 1,
            'hasNextPage': false,
            'hasPreviousPage': false,
          });
        });

        final repo = OverdueRepository(
          apiClient: apiClient,
          db: db,
          isEffectivelyOnline: () => online,
        );

        await repo.getOverdue(page: 1, pageSize: 15);
        await repo.getOverdue(page: 1, pageSize: 5);

        online = false;
        final roster = await repo.getOverdue(page: 1, pageSize: 15);
        final preview = await repo.getOverdue(page: 1, pageSize: 5);
        expect(roster.total, 42);
        expect(preview.total, 5);
      });
    },
  );
}
