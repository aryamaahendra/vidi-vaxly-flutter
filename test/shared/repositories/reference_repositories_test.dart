import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/wilayah.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';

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

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
    apiClient = ApiClient(dio: dio, tokenStorage: FakeTokenStorage());
  });

  group('CatalogsRepository HTTP Adapter', () {
    test('getCatalogs queries /api/v1/meta/catalogs successfully', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        expect(options.path, '/api/v1/meta/catalogs');
        return jsonResponse({
          'vaccines': [
            {'id': 'vac_1', 'name': 'BCG', 'doses': []},
          ],
          'reactionTypes': [
            {'id': 'rx_1', 'name': 'Demam'},
          ],
        }, 200);
      });

      final repo = CatalogsRepository(apiClient: apiClient);
      final catalogs = await repo.getCatalogs();
      expect(catalogs.vaccines.length, 1);
      expect(catalogs.vaccines.first.name, 'BCG');
      expect(catalogs.reactionTypes.first.name, 'Demam');
    });

    test(
      'getVaccines queries /api/v1/vaccines with query parameters',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          expect(options.path, '/api/v1/vaccines');
          expect(options.queryParameters['page'], 2);
          expect(options.queryParameters['pageSize'], 10);
          expect(options.queryParameters['search'], 'Polio');
          return jsonResponse({
            'items': [
              {'id': 'vac_polio', 'name': 'Polio (bOPV)', 'doses': []},
            ],
            'total': 1,
            'page': 2,
            'pageSize': 10,
            'totalPages': 1,
          }, 200);
        });

        final repo = CatalogsRepository(apiClient: apiClient);
        final res = await repo.getVaccines(
          page: 2,
          pageSize: 10,
          search: 'Polio',
        );
        expect(res.items.length, 1);
        expect(res.page, 2);
      },
    );

    test('getReactionTypes queries /api/v1/reaction-types', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        expect(options.path, '/api/v1/reaction-types');
        return jsonResponse({
          'items': [
            {'id': 'rx_1', 'name': 'Bengkak'},
          ],
          'total': 1,
          'page': 1,
          'pageSize': 15,
          'totalPages': 1,
        }, 200);
      });

      final repo = CatalogsRepository(apiClient: apiClient);
      final res = await repo.getReactionTypes();
      expect(res.items.first.name, 'Bengkak');
    });

    test('Translates 401 and 404 into structured AppException', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {'code': 'NOT_FOUND', 'message': 'Resource missing'},
        }, 404);
      });

      final repo = CatalogsRepository(apiClient: apiClient);
      expect(
        () => repo.getCatalogs(),
        throwsA(
          isA<AppException>()
              .having((e) => e.code, 'code', AppErrorCode.notFound)
              .having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });
  });

  group('FacilityRepository HTTP Adapter', () {
    test('getMyFacilities queries /api/v1/facilities/my', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        expect(options.path, '/api/v1/facilities/my');
        return jsonResponse([
          {
            'id': 'fac_1',
            'name': 'Posyandu Melati',
            'type': 'POSYANDU',
            'active': true,
          },
        ], 200);
      });

      final repo = FacilityRepository(apiClient: apiClient);
      final list = await repo.getMyFacilities();
      expect(list.length, 1);
      expect(list.first.name, 'Posyandu Melati');
      expect(list.first.type, FacilityType.posyandu);
    });

    test('getFacilities queries /api/v1/facilities with filters', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        expect(options.path, '/api/v1/facilities');
        expect(options.queryParameters['wilayahId'], 'wil_123');
        expect(options.queryParameters['type'], 'PUSKESMAS');
        return jsonResponse({
          'items': [
            {
              'id': 'fac_pusk',
              'name': 'Puskesmas Dolo',
              'type': 'PUSKESMAS',
              'active': true,
            },
          ],
          'total': 1,
          'page': 1,
          'pageSize': 15,
          'totalPages': 1,
        }, 200);
      });

      final repo = FacilityRepository(apiClient: apiClient);
      final res = await repo.getFacilities(
        wilayahId: 'wil_123',
        type: FacilityType.puskesmas,
      );
      expect(res.items.first.name, 'Puskesmas Dolo');
    });

    test('getFacilities supports pageSize: 1000', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        expect(options.path, '/api/v1/facilities');
        expect(options.queryParameters['pageSize'], 1000);
        return jsonResponse({
          'items': [],
          'total': 0,
          'page': 1,
          'pageSize': 1000,
          'totalPages': 0,
        }, 200);
      });

      final repo = FacilityRepository(apiClient: apiClient);
      final res = await repo.getFacilities(pageSize: 1000);
      expect(res.pageSize, 1000);
    });
  });

  group('WilayahRepository HTTP Adapter', () {
    test(
      'getWilayah queries /api/v1/wilayah with level and parentId filters',
      () async {
        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          expect(options.path, '/api/v1/wilayah');
          expect(options.queryParameters['level'], 'DESA_KELURAHAN');
          expect(options.queryParameters['parentId'], 'wil_kec_1');
          return jsonResponse({
            'items': [
              {
                'id': 'wil_desa_1',
                'level': 'DESA_KELURAHAN',
                'code': '72.10.12.2011',
                'name': 'KABOBONA',
                'parentId': 'wil_kec_1',
                'active': true,
              },
            ],
            'total': 1,
            'page': 1,
            'pageSize': 15,
            'totalPages': 1,
          }, 200);
        });

        final repo = WilayahRepository(apiClient: apiClient);
        final res = await repo.getWilayah(
          level: WilayahLevel.desaKelurahan,
          parentId: 'wil_kec_1',
        );
        expect(res.items.first.name, 'KABOBONA');
        expect(res.items.first.level, WilayahLevel.desaKelurahan);
      },
    );
  });

  test('getWilayah supports pageSize: 1000', () async {
    dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
      expect(options.path, '/api/v1/wilayah');
      expect(options.queryParameters['pageSize'], 1000);
      return jsonResponse({
        'items': [],
        'total': 0,
        'page': 1,
        'pageSize': 1000,
        'totalPages': 0,
      }, 200);
    });

    final repo = WilayahRepository(apiClient: apiClient);
    final res = await repo.getWilayah(pageSize: 1000);
    expect(res.pageSize, 1000);
  });

  group('ImmunizationStatusRepository HTTP Adapter', () {
    test('getStatus queries /api/v1/immunizations/status/:childId with UTC midnight asOf', () async {
      final asOfDate = DateTime(2026, 3, 1, 14, 30);

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        expect(options.path, '/api/v1/immunizations/status/ch_test_99');
        expect(options.queryParameters['asOf'], '2026-03-01T00:00:00.000Z');
        return jsonResponse({
          'childId': 'ch_test_99',
          'childOverallStatus': 'complete_for_age',
          'seriesCompletion': {
            'isComplete': true,
            'totalSeries': 5,
            'completedSeries': 5,
          },
          'vaccines': [],
          'overdueDoses': [],
          'nextDueDoses': [],
        }, 200);
      });

      final repo = ImmunizationStatusRepository(apiClient: apiClient);
      final res = await repo.getStatus('ch_test_99', asOf: asOfDate);
      expect(res.childId, 'ch_test_99');
      expect(res.childOverallStatus, ChildOverallStatus.completeForAge);
      expect(res.seriesCompletion?.isComplete, isTrue);
    });
  });
}
