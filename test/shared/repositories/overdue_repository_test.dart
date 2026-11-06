import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';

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

void main() {
  late Dio dio;
  late ApiClient apiClient;
  late OverdueRepository repository;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    apiClient = ApiClient(dio: dio, tokenStorage: FakeTokenStorage());
    repository = OverdueRepository(apiClient: apiClient);
  });

  group('OverdueRepository HTTP Adapter', () {
    test('getOverdue serializes query parameters correctly and omits null/empty values', () async {
      RequestOptions? capturedOptions;
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        capturedOptions = options;
        return jsonResponse({
          'items': [],
          'total': 0,
          'page': 1,
          'pageSize': 15,
          'totalPages': 0,
          'hasNextPage': false,
          'hasPreviousPage': false,
        }, 200);
      });

      // Default call without filters - ADR 0012 union behavior
      await repository.getOverdue();

      expect(capturedOptions, isNotNull);
      expect(capturedOptions!.path, AppConfig.overdueImmunizationsEndpoint);
      expect(capturedOptions!.queryParameters['page'], 1);
      expect(capturedOptions!.queryParameters['pageSize'], 15);
      expect(capturedOptions!.queryParameters.containsKey('search'), isFalse);
      expect(
        capturedOptions!.queryParameters.containsKey('facilityId'),
        isFalse,
      );
      expect(
        capturedOptions!.queryParameters.containsKey('wilayahId'),
        isFalse,
      );
      expect(
        capturedOptions!.queryParameters.containsKey('vaccineName'),
        isFalse,
      );
      expect(
        capturedOptions!.queryParameters.containsKey('overdueRange'),
        isFalse,
      );
      expect(capturedOptions!.queryParameters.containsKey('sex'), isFalse);
      expect(capturedOptions!.queryParameters.containsKey('asOf'), isFalse);

      // Call with all filters populated
      final asOfDate = DateTime(2024, 3, 15, 14, 30);
      await repository.getOverdue(
        page: 2,
        pageSize: 10,
        search: '  Rizky  ',
        facilityId: 'fac_123',
        wilayahId: 'wil_456',
        vaccineName: 'Polio 2',
        overdueRange: OverdueRange.oneToThreeMonths,
        sex: ChildSex.male,
        asOf: asOfDate,
      );

      expect(capturedOptions!.queryParameters['page'], 2);
      expect(capturedOptions!.queryParameters['pageSize'], 10);
      expect(capturedOptions!.queryParameters['search'], 'Rizky');
      expect(capturedOptions!.queryParameters['facilityId'], 'fac_123');
      expect(capturedOptions!.queryParameters['wilayahId'], 'wil_456');
      expect(capturedOptions!.queryParameters['vaccineName'], 'Polio 2');
      expect(capturedOptions!.queryParameters['overdueRange'], '1_to_3_months');
      expect(capturedOptions!.queryParameters['sex'], 'MALE');
      expect(
        capturedOptions!.queryParameters['asOf'],
        '2024-03-15T00:00:00.000Z',
      );
    });

    test(
      'getOverdue parses 200 response with overdue items correctly',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          return jsonResponse({
            'items': [
              {
                'id': 'ov_1',
                'name': 'Muhammad Rizky',
                'medicalRecordId': 'IMN-2024-00042',
                'facilityId': 'fac_1',
                'facilityName': 'Posyandu Mawar',
                'wilayahId': 'wil_1',
                'wilayahName': 'Desa Kabobona',
                'dateOfBirth': '2023-06-15T00:00:00.000Z',
                'sex': 'MALE',
                'daysOverdue': 14,
                'guardians': [
                  {
                    'id': 'cg_1',
                    'name': 'Siti Rahma',
                    'phone': '+6281234567890',
                    'relationship': 'MOTHER',
                  },
                ],
                'overdueDoses': [
                  {
                    'vaccineName': 'Polio 2',
                    'doseNumber': 2,
                    'dueDate': '2023-08-15T00:00:00.000Z',
                    'recommendedAgeMonths': 2,
                    'daysOverdue': 14,
                  },
                ],
              },
            ],
            'total': 1,
            'page': 1,
            'pageSize': 15,
            'totalPages': 1,
            'hasNextPage': false,
            'hasPreviousPage': false,
          }, 200);
        });

        final result = await repository.getOverdue();
        expect(result.total, 1);
        expect(result.items.length, 1);
        final child = result.items.first;
        expect(child.id, 'ov_1');
        expect(child.name, 'Muhammad Rizky');
        expect(child.overdueDoses.first.vaccineName, 'Polio 2');
        expect(child.guardians.first.name, 'Siti Rahma');
      },
    );

    test('getOverdue translates DioException to AppException with clear English messages', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {
            'code': 'UNAUTHORIZED',
            'message': 'Token expired or invalid',
          },
        }, 401);
      });

      expect(
        () => repository.getOverdue(),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', AppErrorCode.unauthorized)
              .having(
                (e) => e.message,
                'message',
                contains('Token expired or invalid'),
              ),
        ),
      );
    });
  });

  group('MockOverdueRepository', () {
    late MockOverdueRepository mockRepo;

    setUp(() {
      mockRepo = MockOverdueRepository();
    });

    test('has at least 10 realistic overdue children', () async {
      final res = await mockRepo.getOverdue(pageSize: 50);
      expect(res.total, greaterThanOrEqualTo(10));
      expect(res.items.length, greaterThanOrEqualTo(10));
    });

    test('filters by search across name and medicalRecordId', () async {
      final byName = await mockRepo.getOverdue(search: 'Rizky');
      expect(byName.items, isNotEmpty);
      expect(byName.items.every((c) => c.name.contains('Rizky')), isTrue);

      final byMrec = await mockRepo.getOverdue(search: 'IMN-2024-00042');
      expect(byMrec.items.length, 1);
      expect(byMrec.items.first.medicalRecordId, 'IMN-2024-00042');
    });

    test('filters by facilityId, wilayahId, sex, and vaccineName', () async {
      final byFacility = await mockRepo.getOverdue(
        facilityId: 'fac_posyandu_1',
      );
      expect(
        byFacility.items.every((c) => c.facilityId == 'fac_posyandu_1'),
        isTrue,
      );

      final byWilayah = await mockRepo.getOverdue(wilayahId: 'wil_kabobona');
      expect(
        byWilayah.items.every((c) => c.wilayahId == 'wil_kabobona'),
        isTrue,
      );

      final bySex = await mockRepo.getOverdue(sex: ChildSex.female);
      expect(bySex.items.every((c) => c.sex == ChildSex.female), isTrue);

      final byVaccine = await mockRepo.getOverdue(vaccineName: 'Polio');
      expect(
        byVaccine.items.every(
          (c) => c.overdueDoses.any(
            (d) => d.vaccineName.toLowerCase().contains('polio'),
          ),
        ),
        isTrue,
      );
    });

    test('filters by overdueRange enum correctly', () async {
      final under1 = await mockRepo.getOverdue(
        overdueRange: OverdueRange.under1Month,
      );
      expect(under1.items.every((c) => c.daysOverdue < 30), isTrue);

      final oneToThree = await mockRepo.getOverdue(
        overdueRange: OverdueRange.oneToThreeMonths,
      );
      expect(
        oneToThree.items.every(
          (c) => c.daysOverdue >= 30 && c.daysOverdue <= 90,
        ),
        isTrue,
      );

      final overThree = await mockRepo.getOverdue(
        overdueRange: OverdueRange.overThreeMonths,
      );
      expect(overThree.items.every((c) => c.daysOverdue > 90), isTrue);
    });

    test('paginates results accurately', () async {
      final page1 = await mockRepo.getOverdue(page: 1, pageSize: 3);
      expect(page1.items.length, 3);
      expect(page1.page, 1);
      expect(page1.hasNextPage, isTrue);
      expect(page1.hasPreviousPage, isFalse);

      final page2 = await mockRepo.getOverdue(page: 2, pageSize: 3);
      expect(page2.items.length, 3);
      expect(page2.page, 2);
      expect(page2.hasPreviousPage, isTrue);

      // Verify no duplicate IDs between page 1 and page 2
      final page1Ids = page1.items.map((e) => e.id).toSet();
      final page2Ids = page2.items.map((e) => e.id).toSet();
      expect(page1Ids.intersection(page2Ids), isEmpty);
    });
  });
}
