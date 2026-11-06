import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/features/schedules/data/models/posyandu_schedule.dart';
import 'package:my_app/features/schedules/data/repositories/posyandu_schedules_repository.dart';

import '../../../../helpers/fake_token_storage.dart';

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
  group('PosyanduSchedulesRepository HTTP Adapter & Wire Contract', () {
    late Dio dio;
    late ApiClient apiClient;
    late PosyanduSchedulesRepository repository;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
      apiClient = ApiClient(dio: dio, tokenStorage: FakeTokenStorage());
      repository = PosyanduSchedulesRepository(apiClient: apiClient);
    });

    test(
      'getSchedules sends OpenAPI query parameters and decodes response',
      () async {
        RequestOptions? recordedOptions;

        dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
          recordedOptions = options;
          return jsonResponse({
            'items': [
              {
                'id': 'sch_1',
                'facilityId': 'fac_1',
                'facilityName': 'Posyandu Melati',
                'scheduledDate': '2026-11-06T00:00:00.000Z',
                'startTime': '08:00',
                'endTime': '11:00',
                'status': 'TODAY',
                'eligibleChildrenCount': 10,
                'servedChildrenCount': 4,
                'totalSuggestedDoses': 14,
              },
            ],
            'total': 1,
            'page': 1,
            'pageSize': 15,
            'totalPages': 1,
          }, 200);
        });

        final result = await repository.getSchedules(
          page: 1,
          pageSize: 15,
          status: PosyanduScheduleStatus.today,
          mySchedules: true,
          facilityId: 'fac_1',
          search: 'Melati',
        );

        expect(recordedOptions, isNotNull);
        expect(recordedOptions!.path, AppConfig.posyanduSchedulesEndpoint);
        expect(recordedOptions!.queryParameters['page'], 1);
        expect(recordedOptions!.queryParameters['pageSize'], 15);
        expect(recordedOptions!.queryParameters['status'], 'TODAY');
        expect(recordedOptions!.queryParameters['mySchedules'], true);
        expect(recordedOptions!.queryParameters['facilityId'], 'fac_1');
        expect(recordedOptions!.queryParameters['search'], 'Melati');

        expect(result.items.length, 1);
        final item = result.items.first;
        expect(item.id, 'sch_1');
        expect(item.facilityName, 'Posyandu Melati');
        expect(item.status, PosyanduScheduleStatus.today);
      },
    );

    test('getSchedules omits staffId, wilayahId, month, dateFrom, dateTo and null/empty filters', () async {
      RequestOptions? recordedOptions;

      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        recordedOptions = options;
        return jsonResponse({
          'items': [],
          'total': 0,
          'page': 1,
          'pageSize': 15,
          'totalPages': 0,
        }, 200);
      });

      await repository.getSchedules(
        page: 1,
        pageSize: 15,
        status: null,
        mySchedules: null,
        facilityId: '   ',
        search: '',
      );

      expect(recordedOptions, isNotNull);
      final qp = recordedOptions!.queryParameters;
      expect(qp.containsKey('staffId'), isFalse);
      expect(qp.containsKey('wilayahId'), isFalse);
      expect(qp.containsKey('month'), isFalse);
      expect(qp.containsKey('dateFrom'), isFalse);
      expect(qp.containsKey('dateTo'), isFalse);
      expect(qp.containsKey('status'), isFalse);
      expect(qp.containsKey('mySchedules'), isFalse);
      expect(qp.containsKey('facilityId'), isFalse);
      expect(qp.containsKey('search'), isFalse);
      expect(qp['page'], 1);
      expect(qp['pageSize'], 15);
    });

    test('getSchedules maps 401 to AppException.unauthorized', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {
            'code': 'UNAUTHORIZED',
            'message': 'Please sign in to continue',
          },
        }, 401);
      });

      expect(
        () => repository.getSchedules(),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', AppErrorCode.unauthorized)
              .having((e) => e.message, 'message', contains('Please sign in')),
        ),
      );
    });

    test('getSchedules maps 404 to AppException.notFound', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {
            'code': 'NOT_FOUND',
            'message': 'Posyandu schedule not found',
          },
        }, 404);
      });

      expect(
        () => repository.getSchedules(),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.code, 'code', AppErrorCode.notFound)
              .having((e) => e.message, 'message', contains('not found')),
        ),
      );
    });

    test('getSchedules maps 500 to AppException.internalError', () async {
      dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {
            'code': 'INTERNAL_ERROR',
            'message': 'Something went wrong on the server',
          },
        }, 500);
      });

      expect(
        () => repository.getSchedules(),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 500)
              .having((e) => e.code, 'code', AppErrorCode.internalError)
              .having((e) => e.message, 'message', contains('went wrong')),
        ),
      );
    });

    test('MockPosyanduSchedulesRepository provides TODAY, UPCOMING, and COMPLETED schedules', () async {
      final mockRepo = MockPosyanduSchedulesRepository();
      final result = await mockRepo.getSchedules(page: 1, pageSize: 15);

      expect(result.items, isNotEmpty);
      expect(
        result.items.any((s) => s.status == PosyanduScheduleStatus.today),
        isTrue,
      );
      expect(
        result.items.any((s) => s.status == PosyanduScheduleStatus.upcoming),
        isTrue,
      );
      expect(
        result.items.any((s) => s.status == PosyanduScheduleStatus.completed),
        isTrue,
      );
    });

    test('MockPosyanduSchedulesRepository filters by mySchedules', () async {
      final mockRepo = MockPosyanduSchedulesRepository();
      final myResult = await mockRepo.getSchedules(mySchedules: true);
      expect(myResult.items, isNotEmpty);
      for (final item in myResult.items) {
        final matchesStaff = item.staff.any(
          (st) =>
              st.id == 'usr_staff_1' ||
              st.id == 'usr_staff_melati' ||
              st.email == 'siti@posyandu.id',
        );
        final matchesFacility = item.facilityId == 'fac_posyandu_melati';
        expect(matchesStaff || matchesFacility, isTrue);
      }
    });

    test(
      'MockPosyanduSchedulesRepository filters by facilityId and search',
      () async {
        final mockRepo = MockPosyanduSchedulesRepository();

        final facilityResult = await mockRepo.getSchedules(
          facilityId: 'fac_posyandu_melati',
        );
        expect(facilityResult.items, isNotEmpty);
        for (final item in facilityResult.items) {
          expect(item.facilityId, 'fac_posyandu_melati');
        }

        final searchResult = await mockRepo.getSchedules(search: 'Mawar');
        expect(searchResult.items, isNotEmpty);
        for (final item in searchResult.items) {
          final match =
              item.facilityName.contains('Mawar') ||
              (item.wilayahName?.contains('Mawar') ?? false) ||
              item.staff.any((st) => st.name.contains('Mawar'));
          expect(match, isTrue);
        }
      },
    );
  });
}
