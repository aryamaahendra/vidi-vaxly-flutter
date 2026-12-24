import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/config/app_config.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_guardian_input.dart';
import 'package:aldol/features/children/data/models/child_registration_result.dart';
import 'package:aldol/features/children/data/models/create_child_request.dart';
import 'package:aldol/features/children/data/models/update_child_request.dart';
import 'package:aldol/features/children/data/repositories/children_repository.dart';
import 'package:aldol/shared/models/immunization_status.dart';

import '../../helpers/fake_token_storage.dart';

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

ResponseBody jsonResponse(dynamic data, int statusCode) {
  final jsonString = jsonEncode(data);
  return ResponseBody.fromString(
    jsonString,
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody svgResponse(String svg, int statusCode) {
  return ResponseBody.fromString(
    svg,
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['image/svg+xml'],
    },
  );
}

void main() {
  late Dio dio;
  late ApiClient apiClient;
  late ChildrenRepository repository;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    apiClient = ApiClient(dio: dio, tokenStorage: FakeTokenStorage());
    repository = ChildrenRepository(apiClient: apiClient);
  });

  group('ChildrenRepository HTTP Adapter', () {
    test('getChildren serializes query parameters correctly', () async {
      RequestOptions? captured;
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        captured = options;
        return jsonResponse({
          'items': [],
          'total': 0,
          'page': 1,
          'pageSize': 15,
          'totalPages': 0,
        }, 200);
      });

      await repository.getChildren(
        page: 2,
        pageSize: 20,
        search: 'Rizky',
        sex: ChildSex.male,
        facilityId: 'fac_1',
        wilayahId: 'wil_1',
        guardianProfileId: 'gp_1',
        immunizationStatus: ChildOverallStatus.upToDate,
      );

      expect(captured, isNotNull);
      expect(captured!.path, AppConfig.childrenEndpoint);
      expect(captured!.queryParameters['page'], 2);
      expect(captured!.queryParameters['pageSize'], 20);
      expect(captured!.queryParameters['search'], 'Rizky');
      expect(captured!.queryParameters['sex'], 'MALE');
      expect(captured!.queryParameters['facilityId'], 'fac_1');
      expect(captured!.queryParameters['wilayahId'], 'wil_1');
      expect(captured!.queryParameters['guardianProfileId'], 'gp_1');
      expect(captured!.queryParameters['immunizationStatus'], 'up_to_date');
    });

    test('getChildren parses seriesCompletion on immunizationStatus from OpenAPI v1.1.0 payload', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'items': [
            {
              'id': 'ch_1',
              'name': 'Muhammad Rizky',
              'medicalRecordId': 'IMN-2024-00042',
              'dateOfBirth': '2024-01-15T00:00:00.000Z',
              'sex': 'MALE',
              'wilayah': {
                'id': 'wil_1',
                'name': 'Kabobona',
                'code': '72.10.12.2011',
                'level': 'DESA_KELURAHAN',
              },
              'guardians': [],
              'immunizationStatus': {
                'childId': 'ch_1',
                'childOverallStatus': 'up_to_date',
                'seriesCompletion': {
                  'isComplete': true,
                  'totalSeries': 5,
                  'completedSeries': 5,
                },
              },
            },
          ],
          'total': 1,
          'page': 1,
          'pageSize': 15,
          'totalPages': 1,
        }, 200);
      });

      final result = await repository.getChildren();
      expect(result.items.length, 1);
      final item = result.items.first;
      expect(item.immunizationStatus, isNotNull);
      expect(item.immunizationStatus!.childOverallStatus, 'up_to_date');
      expect(item.immunizationStatus!.seriesCompletion, isNotNull);
      expect(item.immunizationStatus!.seriesCompletion!.isComplete, isTrue);
      expect(item.immunizationStatus!.seriesCompletion!.totalSeries, 5);
      expect(item.immunizationStatus!.seriesCompletion!.completedSeries, 5);
    });

    test('createChild returns ChildRegistrationSuccess on 201', () async {
      RequestOptions? captured;
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        captured = options;
        return jsonResponse({
          'id': 'ch_created_1',
          'name': 'Muhammad Rizky',
          'dateOfBirth': '2024-01-15T00:00:00.000Z',
          'sex': 'MALE',
          'medicalRecordId': 'IMN-2024-00042',
          'active': true,
          'wilayah': {
            'id': 'wil_kabobona',
            'name': 'Kabobona',
            'level': 'DESA_KELURAHAN',
          },
          'guardians': [],
        }, 201);
      });

      final result = await repository.createChild(
        CreateChildRequest(
          name: 'Muhammad Rizky',
          dateOfBirth: DateTime(2024, 1, 15, 10, 30),
          sex: ChildSex.male,
          wilayahId: 'wil_kabobona',
          guardian: const ChildGuardianInput(
            relationshipType: ChildRelationshipType.mother,
          ),
        ),
      );

      expect(result, isA<ChildRegistrationSuccess>());
      final success = result as ChildRegistrationSuccess;
      expect(success.child.id, 'ch_created_1');
      expect(success.child.medicalRecordId, 'IMN-2024-00042');
      expect(
        (captured!.data as Map)['dateOfBirth'],
        '2024-01-15T00:00:00.000Z',
      );
      expect(
        captured!.headers['Idempotency-Key'],
        allOf(isA<String>(), isNotEmpty),
      );
    });

    test('createChild sends caller-provided Idempotency-Key header', () async {
      RequestOptions? captured;
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        captured = options;
        return jsonResponse({
          'id': 'ch_created_2',
          'name': 'Aisyah',
          'dateOfBirth': '2024-02-10T00:00:00.000Z',
          'sex': 'FEMALE',
          'medicalRecordId': 'IMN-2024-00043',
          'active': true,
          'wilayah': {
            'id': 'wil_kabobona',
            'name': 'Kabobona',
            'level': 'DESA_KELURAHAN',
          },
          'guardians': [],
        }, 200);
      });

      const key = '11111111-2222-4333-8444-555555555555';
      await repository.createChild(
        CreateChildRequest(
          name: 'Aisyah',
          dateOfBirth: DateTime(2024, 2, 10),
          sex: ChildSex.female,
          wilayahId: 'wil_kabobona',
          guardian: const ChildGuardianInput(
            relationshipType: ChildRelationshipType.mother,
          ),
        ),
        idempotencyKey: key,
      );

      expect(captured!.headers['Idempotency-Key'], key);
    });

    test(
      'createChild extracts guardianProfileId on 409 guardian conflict',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          return jsonResponse({
            'error': {
              'code': 'CONFLICT',
              'message': 'Guardian with this NIK already registered',
              'details': {'guardianProfileId': 'gp_existing_999'},
            },
          }, 409);
        });

        final result = await repository.createChild(
          CreateChildRequest(
            name: 'Muhammad Rizky',
            dateOfBirth: DateTime(2024, 1, 15),
            sex: ChildSex.male,
            wilayahId: 'wil_kabobona',
            guardian: const ChildGuardianInput(
              relationshipType: ChildRelationshipType.mother,
              nik: '3201015505900001',
            ),
          ),
        );

        expect(result, isA<ChildRegistrationGuardianConflict>());
        final conflict = result as ChildRegistrationGuardianConflict;
        expect(conflict.guardianProfileId, 'gp_existing_999');
        expect(conflict.message, contains('Guardian with this NIK'));
      },
    );

    test(
      'createChild extracts medicalRecordId on 409 child NIK conflict',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          return jsonResponse({
            'error': {
              'code': 'CONFLICT',
              'message': 'Child with this NIK already registered',
              'details': {'medicalRecordId': 'IMN-2024-00042'},
            },
          }, 409);
        });

        final result = await repository.createChild(
          CreateChildRequest(
            name: 'Muhammad Rizky',
            nik: '3201010101230001',
            dateOfBirth: DateTime(2024, 1, 15),
            sex: ChildSex.male,
            wilayahId: 'wil_kabobona',
            guardian: const ChildGuardianInput(
              relationshipType: ChildRelationshipType.mother,
            ),
          ),
        );

        expect(result, isA<ChildRegistrationDuplicateNikConflict>());
        final conflict = result as ChildRegistrationDuplicateNikConflict;
        expect(conflict.medicalRecordId, 'IMN-2024-00042');
        expect(conflict.message, contains('Child with this NIK'));
      },
    );

    test('getChild returns ChildDetail on 200', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'id': 'ch_1',
          'name': 'Muhammad Rizky',
          'dateOfBirth': '2024-01-15T00:00:00.000Z',
          'sex': 'MALE',
          'medicalRecordId': 'IMN-2024-00042',
          'active': true,
          'wilayah': {
            'id': 'wil_kabobona',
            'name': 'Kabobona',
            'level': 'DESA_KELURAHAN',
          },
          'guardians': [],
        }, 200);
      });

      final detail = await repository.getChild('ch_1');
      expect(detail.id, 'ch_1');
      expect(detail.name, 'Muhammad Rizky');
    });

    test('updateChild submits PATCH with modified fields', () async {
      RequestOptions? captured;
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        captured = options;
        return jsonResponse({
          'id': 'ch_1',
          'name': 'Updated Name',
          'dateOfBirth': '2024-01-15T00:00:00.000Z',
          'sex': 'MALE',
          'medicalRecordId': 'IMN-2024-00042',
          'active': true,
          'wilayah': {
            'id': 'wil_new',
            'name': 'New Wilayah',
            'level': 'DESA_KELURAHAN',
          },
          'guardians': [],
        }, 200);
      });

      final result = await repository.updateChild(
        'ch_1',
        UpdateChildRequest(
          name: 'Updated Name',
          dateOfBirth: DateTime(2024, 2, 20, 11, 0),
          wilayahId: 'wil_new',
        ),
      );

      expect(captured!.method, 'PATCH');
      expect(captured!.path, AppConfig.childDetailEndpoint('ch_1'));
      expect(result.child.name, 'Updated Name');
      expect(result.queuedOffline, isFalse);
      expect(
        (captured!.data as Map)['dateOfBirth'],
        '2024-02-20T00:00:00.000Z',
      );
    });

    test(
      'updateChild maps 403 FORBIDDEN to clear clinical guidance message',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {
                'code': 'FORBIDDEN',
                'message': 'Tenancy violation: outside assigned catchment',
              },
            }),
            403,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        });

        expect(
          () => repository.updateChild(
            'ch_1',
            const UpdateChildRequest(name: 'Updated Name'),
          ),
          throwsA(
            isA<AppException>()
                .having((e) => e.statusCode, 'statusCode', 403)
                .having((e) => e.code, 'code', AppErrorCode.forbidden)
                .having(
                  (e) => e.message,
                  'message',
                  "You can only edit children registered in your facility's Wilayah or who have visited your facility. Record a visit first or ask an Admin.",
                ),
          ),
        );
      },
    );

    test(
      'updateChild extracts medicalRecordId on 409 child NIK conflict',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          return jsonResponse({
            'error': {
              'code': 'CONFLICT',
              'message': 'Child with this NIK already registered',
              'details': {'medicalRecordId': 'IMN-2024-00042'},
            },
          }, 409);
        });

        expect(
          () => repository.updateChild(
            'ch_1',
            const UpdateChildRequest(
              name: 'Updated Name',
              nik: '3201010101230001',
            ),
          ),
          throwsA(
            isA<AppException>()
                .having((e) => e.statusCode, 'statusCode', 409)
                .having((e) => e.code, 'code', AppErrorCode.conflict)
                .having(
                  (e) => e.conflictingMedicalRecordId,
                  'conflictingMedicalRecordId',
                  'IMN-2024-00042',
                ),
          ),
        );
      },
    );

    test(
      'getCardBarcodeSvg fetches plain-text SVG with accept header',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          expect(options.responseType, ResponseType.plain);
          expect(options.headers['Accept'], 'image/svg+xml');
          return svgResponse('<svg id="barcode">test</svg>', 200);
        });

        final svg = await repository.getCardBarcodeSvg('ch_1');
        expect(svg, '<svg id="barcode">test</svg>');
      },
    );

    test('getCardQrCodeSvg handles 404 json error body cleanly', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'error': {'code': 'NOT_FOUND', 'message': 'Child not found'},
          }),
          404,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      expect(
        () => repository.getCardQrCodeSvg('ch_missing'),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.code, 'code', AppErrorCode.notFound)
              .having((e) => e.message, 'message', 'Child not found'),
        ),
      );
    });

    test('lookupTriage returns ClinicalTriage on 200', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'id': 'ch_1',
          'name': 'Muhammad Rizky',
          'sex': 'MALE',
          'dateOfBirth': '2024-01-15T00:00:00.000Z',
          'medicalRecordId': 'IMN-2024-00042',
          'active': true,
          'wilayah': {'id': 'wil_1', 'name': 'Kabobona'},
          'guardians': [],
          'immunizationStatus': {
            'childId': 'ch_1',
            'childOverallStatus': 'up_to_date',
            'dosesCompleted': 3,
            'vaccines': [],
            'overdueDoses': [],
            'nextDueDoses': [],
            'dosesDueToday': [],
          },
          'latestGrowthMeasurement': null,
          'recentVisits': [],
        }, 200);
      });

      final triage = await repository.lookupTriage('IMN-2024-00042');
      expect(triage, isNotNull);
      expect(triage!.medicalRecordId, 'IMN-2024-00042');
    });

    test('lookupTriage returns null on 404 not found cleanly', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {'code': 'NOT_FOUND', 'message': 'Child not found'},
        }, 404);
      });

      final triage = await repository.lookupTriage('IMN-UNKNOWN');
      expect(triage, isNull);
    });
  });

  group('MockChildrenRepository', () {
    test('supports roster, search, registration, and triage lookup', () async {
      final mockRepo = MockChildrenRepository();

      // List
      final roster = await mockRepo.getChildren();
      expect(roster.items.isNotEmpty, isTrue);
      expect(
        roster.items.first.immunizationStatus?.seriesCompletion,
        isNotNull,
      );
      expect(
        roster.items.first.immunizationStatus!.seriesCompletion!.totalSeries,
        5,
      );
      expect(
        roster
            .items
            .first
            .immunizationStatus!
            .seriesCompletion!
            .completedSeries,
        4,
      );
      expect(
        roster.items.first.immunizationStatus!.seriesCompletion!.isComplete,
        isFalse,
      );

      // Search
      final searchResult = await mockRepo.getChildren(search: 'Aisyah');
      expect(searchResult.items.length, 1);
      expect(searchResult.items.first.name, 'Aisyah Putri');

      // Triage lookup
      final triage = await mockRepo.lookupTriage('imn-2024-00042');
      expect(triage, isNotNull);
      expect(triage!.name, 'Muhammad Rizky');

      // Triage lookup 404
      final notFound = await mockRepo.lookupTriage('IMN-9999');
      expect(notFound, isNull);

      // Barcode & QR SVG
      final barcode = await mockRepo.getCardBarcodeSvg('ch_mock_1');
      expect(barcode, contains('<svg'));
      expect(barcode, contains('IMN-2024-00042'));

      final qrcode = await mockRepo.getCardQrCodeSvg('ch_mock_1');
      expect(qrcode, contains('<svg'));

      // Create child success
      final createResult = await mockRepo.createChild(
        CreateChildRequest(
          name: 'Bayi Baru',
          dateOfBirth: DateTime.now(),
          sex: ChildSex.female,
          wilayahId: 'wil_kabobona',
          guardian: const ChildGuardianInput(
            relationshipType: ChildRelationshipType.mother,
            name: 'Ibu Baru',
          ),
        ),
      );
      expect(createResult, isA<ChildRegistrationSuccess>());

      // Duplicate child NIK
      final dupNikResult = await mockRepo.createChild(
        CreateChildRequest(
          name: 'Bayi Duplicate',
          nik: '3201010101230001',
          dateOfBirth: DateTime.now(),
          sex: ChildSex.male,
          wilayahId: 'wil_kabobona',
          guardian: const ChildGuardianInput(
            relationshipType: ChildRelationshipType.father,
          ),
        ),
      );
      expect(dupNikResult, isA<ChildRegistrationDuplicateNikConflict>());

      // Duplicate guardian NIK
      final dupGuardianResult = await mockRepo.createChild(
        CreateChildRequest(
          name: 'Bayi Sibling',
          dateOfBirth: DateTime.now(),
          sex: ChildSex.male,
          wilayahId: 'wil_kabobona',
          guardian: const ChildGuardianInput(
            relationshipType: ChildRelationshipType.mother,
            nik: '3201015505900001',
          ),
        ),
      );
      expect(dupGuardianResult, isA<ChildRegistrationGuardianConflict>());

      // Update child duplicate NIK in mock mode
      expect(
        () => mockRepo.updateChild(
          'ch_mock_2',
          const UpdateChildRequest(nik: '3201010101230001'),
        ),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.code, 'code', AppErrorCode.conflict)
              .having(
                (e) => e.conflictingMedicalRecordId,
                'conflictingMedicalRecordId',
                'IMN-2024-00042',
              ),
        ),
      );
    });
  });
}
