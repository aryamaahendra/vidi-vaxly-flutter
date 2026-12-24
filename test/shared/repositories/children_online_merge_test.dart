import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/config/app_config.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/sync/offline_read_helper.dart';
import 'package:aldol/core/sync/sync_constants.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/repositories/children_local_store.dart';
import 'package:aldol/shared/repositories/children_repository.dart';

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

Map<String, dynamic> _childListItemJson({
  required String id,
  String? clientId,
  required String name,
  String medicalRecordId = 'IMN-2026-0001',
  String sex = 'FEMALE',
  String wilayahId = 'wil_1',
  String wilayahName = 'Desa Kabobona',
  String dateOfBirth = '2025-01-15T00:00:00.000Z',
  List<Map<String, dynamic>> guardians = const [],
  Map<String, dynamic>? immunizationStatus,
  String? lastVisitDate,
  Map<String, dynamic>? latestGrowthMeasurement,
  int version = 1,
  bool isProvisional = false,
}) => {
  'id': id,
  'clientId': ?clientId,
  'name': name,
  'medicalRecordId': medicalRecordId,
  'dateOfBirth': dateOfBirth,
  'sex': sex,
  'wilayah': {'id': wilayahId, 'name': wilayahName},
  'guardians': guardians,
  'immunizationStatus': ?immunizationStatus,
  'lastVisitDate': ?lastVisitDate,
  'latestGrowthMeasurement': ?latestGrowthMeasurement,
  'version': version,
  'isProvisional': isProvisional,
};

Map<String, dynamic> _childDetailJson({
  required String id,
  String? clientId,
  required String name,
  String medicalRecordId = 'IMN-2026-0001',
  String sex = 'FEMALE',
  String wilayahId = 'wil_1',
  String wilayahName = 'Desa Kabobona',
  String dateOfBirth = '2025-01-15T00:00:00.000Z',
  String? nik,
  String? contraindicationNotes,
  List<Map<String, dynamic>> guardians = const [],
  int version = 1,
  bool isProvisional = false,
}) => {
  'id': id,
  'clientId': ?clientId,
  'name': name,
  'medicalRecordId': medicalRecordId,
  'dateOfBirth': dateOfBirth,
  'sex': sex,
  'active': true,
  'wilayah': {'id': wilayahId, 'name': wilayahName},
  'nik': ?nik,
  'contraindicationNotes': ?contraindicationNotes,
  'guardians': guardians,
  'version': version,
  'isProvisional': isProvisional,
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

  ChildrenRepository createRepo({required bool online}) => ChildrenRepository(
    apiClient: apiClient,
    db: db,
    isEffectivelyOnline: () => online,
    currentUserId: () => 'user-1',
  );

  group('Online ChildrenRepository.getChildren() merge (M3)', () {
    test('prepends matching provisional children on page 1 without truncating server items and bumps total', () async {
      await db
          .into(db.cachedWilayah)
          .insert(
            CachedWilayahCompanion.insert(
              id: 'wil_1',
              name: 'Desa Melati',
              rawJson: '{"id":"wil_1","name":"Desa Melati"}',
            ),
          );
      // Matching provisional child with empty wilayah.name (resolved from cache).
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'prov-1',
              clientId: const drift.Value('prov-1'),
              fullName: 'Budi Offline',
              wilayahId: const drift.Value('wil_1'),
              isProvisional: const drift.Value(true),
              rawJson: jsonEncode(
                _childDetailJson(
                  id: 'prov-1',
                  clientId: 'prov-1',
                  name: 'Budi Offline',
                  medicalRecordId: '',
                  sex: 'MALE',
                  wilayahId: 'wil_1',
                  wilayahName: '',
                  isProvisional: true,
                ),
              ),
            ),
          );
      // Non-matching provisional child (wrong sex).
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'prov-2',
              clientId: const drift.Value('prov-2'),
              fullName: 'Siti Offline',
              wilayahId: const drift.Value('wil_1'),
              isProvisional: const drift.Value(true),
              rawJson: jsonEncode(
                _childDetailJson(
                  id: 'prov-2',
                  clientId: 'prov-2',
                  name: 'Siti Offline',
                  medicalRecordId: '',
                  sex: 'FEMALE',
                  wilayahId: 'wil_1',
                  isProvisional: true,
                ),
              ),
            ),
          );

      dio.httpClientAdapter = _StubAdapter((_) async {
        return _jsonResponse({
          'items': [
            _childListItemJson(
              id: 'srv-1',
              name: 'Andi Server',
              sex: 'MALE',
              wilayahId: 'wil_1',
              wilayahName: 'Desa Melati',
            ),
          ],
          'total': 10,
          'page': 1,
          'pageSize': 1,
          'totalPages': 10,
        });
      });

      final repo = createRepo(online: true);
      final page1 = await repo.getChildren(
        page: 1,
        pageSize: 1,
        sex: ChildSex.male,
        wilayahId: 'wil_1',
      );

      expect(page1.items.map((e) => e.id).toList(), ['prov-1', 'srv-1']);
      expect(page1.items.first.wilayah.name, 'Desa Melati');
      expect(page1.total, 11);
      expect(page1.totalPages, 10);
    });

    test('deduplicates provisional child already returned by server', () async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'client-9',
              clientId: const drift.Value('client-9'),
              fullName: 'Budi Local',
              isProvisional: const drift.Value(true),
              rawJson: jsonEncode(
                _childDetailJson(
                  id: 'client-9',
                  clientId: 'client-9',
                  name: 'Budi Local',
                  medicalRecordId: '',
                  isProvisional: true,
                ),
              ),
            ),
          );

      dio.httpClientAdapter = _StubAdapter((_) async {
        return _jsonResponse({
          'items': [
            _childListItemJson(
              id: 'srv-9',
              clientId: 'client-9',
              name: 'Budi Server',
              medicalRecordId: 'IMN-2026-0009',
            ),
          ],
          'total': 1,
          'page': 1,
          'pageSize': 15,
          'totalPages': 1,
        });
      });

      final result = await createRepo(online: true).getChildren(page: 1);
      expect(result.items.length, 1);
      expect(result.items.single.id, 'srv-9');
      expect(result.total, 1);
    });

    test('overlays pending update_child demographics on page 2 while preserving server metrics and skipping write-through', () async {
      await db
          .into(db.cachedWilayah)
          .insert(
            CachedWilayahCompanion.insert(
              id: 'wil_new',
              name: 'Desa Baru',
              rawJson: '{"id":"wil_new","name":"Desa Baru"}',
            ),
          );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'prov-should-not-prepend',
              clientId: const drift.Value('prov-should-not-prepend'),
              fullName: 'Page 1 Only',
              isProvisional: const drift.Value(true),
              rawJson: jsonEncode(
                _childDetailJson(
                  id: 'prov-should-not-prepend',
                  clientId: 'prov-should-not-prepend',
                  name: 'Page 1 Only',
                  medicalRecordId: '',
                  isProvisional: true,
                ),
              ),
            ),
          );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'srv-1',
              serverId: const drift.Value('srv-1'),
              fullName: 'Ayu Edited Locally',
              nik: const drift.Value('3201010101250001'),
              wilayahId: const drift.Value('wil_new'),
              rawJson: jsonEncode(
                _childDetailJson(
                  id: 'srv-1',
                  name: 'Ayu Edited Locally',
                  sex: 'MALE',
                  dateOfBirth: '2025-02-20T00:00:00.000Z',
                  wilayahId: 'wil_new',
                  wilayahName: '',
                  nik: '3201010101250001',
                  contraindicationNotes: 'Alergi berat',
                ),
              ),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-upd-1',
              userId: 'user-1',
              type: OutboxOpType.updateChild,
              targetServerId: const drift.Value('srv-1'),
              payloadJson: '{"name":"Ayu Edited Locally"}',
            ),
          );
      // Child with only a pending visit op must NOT be overlaid with stale cache.
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'srv-2',
              serverId: const drift.Value('srv-2'),
              fullName: 'Stale Local Name',
              rawJson: jsonEncode(
                _childDetailJson(
                  id: 'srv-2',
                  name: 'Stale Local Name',
                  nik: '3201010101250002',
                  contraindicationNotes: 'Keep detail field',
                ),
              ),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-visit-2',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const drift.Value('visit-client-2'),
              payloadJson: '{"childId":"srv-2"}',
            ),
          );

      dio.httpClientAdapter = _StubAdapter((_) async {
        return _jsonResponse({
          'items': [
            _childListItemJson(
              id: 'srv-1',
              name: 'Ayu Old Server',
              sex: 'FEMALE',
              dateOfBirth: '2025-01-15T00:00:00.000Z',
              wilayahId: 'wil_old',
              wilayahName: 'Desa Lama',
              guardians: [
                {'id': 'g-1', 'name': 'Ibu Sari', 'relationshipType': 'MOTHER'},
              ],
              immunizationStatus: {
                'childId': 'srv-1',
                'childOverallStatus': 'overdue',
              },
              lastVisitDate: '2026-10-01T00:00:00.000Z',
              latestGrowthMeasurement: {'weightKg': 9.5, 'heightCm': 74.0},
            ),
            _childListItemJson(id: 'srv-2', name: 'Fresh Server Name'),
          ],
          'total': 20,
          'page': 2,
          'pageSize': 15,
          'totalPages': 2,
        });
      });

      final page2 = await createRepo(online: true).getChildren(page: 2);
      expect(page2.items.length, 2);
      expect(page2.total, 20);

      final item1 = page2.items[0];
      expect(item1.name, 'Ayu Edited Locally');
      expect(item1.sex, ChildSex.male);
      expect(item1.dateOfBirth, DateTime.utc(2025, 2, 20));
      expect(item1.wilayah.id, 'wil_new');
      expect(item1.wilayah.name, 'Desa Baru');
      // Local stub had empty guardians, so server guardians are preserved.
      expect(item1.guardians.single.name, 'Ibu Sari');
      // Server-computed roster fields preserved.
      expect(item1.immunizationStatus?.childOverallStatus, 'overdue');
      expect(item1.lastVisitDate, DateTime.utc(2026, 10, 1));
      expect(item1.latestGrowthMeasurement?.weightKg, 9.5);

      // Visit-only outbox op must not overwrite fresh server demographics.
      expect(page2.items[1].name, 'Fresh Server Name');

      // No write-through occurred: ChildDetail-only fields stay intact in Drift.
      final detail2 = await ChildrenLocalStore(db).getChild('srv-2');
      expect(detail2.name, 'Stale Local Name');
      expect(detail2.nik, '3201010101250002');
      expect(detail2.contraindicationNotes, 'Keep detail field');
    });
  });

  group('ChildrenLocalStore batched read_cache status filter (L1)', () {
    test(
      'filters offline children using prefetched read_cache entries',
      () async {
        final store = ChildrenLocalStore(db);
        for (final (id, name, status) in [
          ('c1', 'Anak Satu', 'overdue'),
          ('c2', 'Anak Dua', 'up_to_date'),
          ('c3', 'Anak Tiga', 'overdue'),
        ]) {
          await db
              .into(db.cachedChildren)
              .insert(
                CachedChildrenCompanion.insert(
                  localId: id,
                  serverId: drift.Value(id),
                  fullName: name,
                  rawJson: jsonEncode(_childDetailJson(id: id, name: name)),
                ),
              );
          await upsertReadCache(
            db,
            cacheKey: 'immunization_status_$id',
            payload: {
              'childId': id,
              'childOverallStatus': status,
              'vaccines': <dynamic>[],
              'overdueDoses': <dynamic>[],
              'nextDueDoses': <dynamic>[],
            },
          );
        }

        final overdue = await store.getChildren(
          page: 1,
          pageSize: 15,
          immunizationStatus: ChildOverallStatus.overdue,
        );
        expect(overdue.items.map((e) => e.id).toList(), ['c1', 'c3']);
        expect(overdue.total, 2);
      },
    );
  });
}
