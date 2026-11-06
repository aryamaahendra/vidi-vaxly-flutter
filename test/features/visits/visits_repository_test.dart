import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/features/visits/data/models/create_visit_request.dart';
import 'package:my_app/features/visits/data/models/update_visit_request.dart';
import 'package:my_app/features/visits/data/models/visit.dart';
import 'package:my_app/features/visits/data/repositories/visits_repository.dart';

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

Map<String, dynamic> sampleVisitJson({
  String id = 'vis_test_1',
  String childId = 'ch_1',
  String status = 'COMMITTED',
  String? idempotencyKey,
}) {
  return {
    'id': id,
    'childId': childId,
    'facilityId': 'fac_1',
    'recordedById': 'usr_1',
    'status': status,
    'committedAt': status == 'COMMITTED' ? '2026-02-01T08:00:00.000Z' : null,
    'committedById': status == 'COMMITTED' ? 'usr_1' : null,
    'committedBy': status == 'COMMITTED'
        ? {'id': 'usr_1', 'name': 'Bidan Nurlina'}
        : null,
    'active': true,
    'visitDate': '2026-02-01T08:00:00.000Z',
    'recordedAt': '2026-02-01T08:00:00.000Z',
    'temperature': 36.6,
    'isDateEstimated': false,
    'idempotencyKey': idempotencyKey,
    'createdAt': '2026-02-01T08:00:00.000Z',
    'updatedAt': '2026-02-01T08:00:00.000Z',
    'facility': {'id': 'fac_1', 'name': 'Posyandu Melati'},
    'recordedBy': {'id': 'usr_1', 'name': 'Bidan Nurlina'},
    'immunizations': [],
    'growthMeasurement': null,
    'kipiReports': [],
  };
}

void main() {
  group('VisitsRepository HTTP', () {
    late ApiClient apiClient;
    late FakeTokenStorage tokenStorage;
    late VisitsRepository repository;
    RequestOptions? lastCapturedRequest;

    setUp(() async {
      tokenStorage = FakeTokenStorage();
      await tokenStorage.saveToken('test_jwt_token');

      apiClient = ApiClient(tokenStorage: tokenStorage);
      repository = VisitsRepository(apiClient: apiClient);
    });

    test(
      'createVisit sends Idempotency-Key header and handles 201 Created',
      () async {
        apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((
          options,
        ) async {
          lastCapturedRequest = options;
          return jsonResponse(
            sampleVisitJson(id: 'vis_201', idempotencyKey: 'idemp-key-1234'),
            201,
          );
        });

        final req = CreateVisitRequest(
          childId: 'ch_1',
          facilityId: 'fac_1',
          visitDate: DateTime(2026, 2, 1, 15, 30),
          commit: true,
        );

        final result = await repository.createVisit(
          req,
          idempotencyKey: 'idemp-key-1234',
        );

        expect(result.id, equals('vis_201'));
        expect(
          lastCapturedRequest?.headers['Idempotency-Key'],
          equals('idemp-key-1234'),
        );
        expect(lastCapturedRequest?.path, equals(AppConfig.visitsEndpoint));
        expect(lastCapturedRequest?.method, equals('POST'));
        expect(
          (lastCapturedRequest?.data as Map)['visitDate'],
          equals('2026-02-01T00:00:00.000Z'),
        );
      },
    );

    test('createVisit treats 200 OK idempotent replay as successful Visit response', () async {
      apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        lastCapturedRequest = options;
        return jsonResponse(
          sampleVisitJson(
            id: 'vis_replayed',
            idempotencyKey: 'idemp-key-replayed',
          ),
          200,
        );
      });

      final req = CreateVisitRequest(
        childId: 'ch_1',
        facilityId: 'fac_1',
        visitDate: DateTime.parse('2026-02-01T08:00:00.000Z'),
      );

      final result = await repository.createVisit(
        req,
        idempotencyKey: 'idemp-key-replayed',
      );

      expect(result.id, equals('vis_replayed'));
      expect(
        lastCapturedRequest?.headers['Idempotency-Key'],
        equals('idemp-key-replayed'),
      );
    });

    test('getVisits queries by childId', () async {
      apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        lastCapturedRequest = options;
        return jsonResponse([
          sampleVisitJson(id: 'vis_1', childId: 'ch_123'),
          sampleVisitJson(id: 'vis_2', childId: 'ch_123'),
        ], 200);
      });

      final list = await repository.getVisits(childId: 'ch_123');

      expect(list.length, equals(2));
      expect(lastCapturedRequest?.queryParameters['childId'], equals('ch_123'));
      expect(lastCapturedRequest?.method, equals('GET'));
    });

    test('getVisit loads single encounter by id', () async {
      apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        lastCapturedRequest = options;
        return jsonResponse(sampleVisitJson(id: 'vis_target'), 200);
      });

      final visit = await repository.getVisit('vis_target');
      expect(visit.id, equals('vis_target'));
      expect(lastCapturedRequest?.path, equals('/api/v1/visits/vis_target'));
    });

    test('updateVisit issues PATCH to update uncommitted draft', () async {
      apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        lastCapturedRequest = options;
        return jsonResponse(
          sampleVisitJson(id: 'vis_draft', status: 'UNCOMMITTED'),
          200,
        );
      });

      final visit = await repository.updateVisit(
        'vis_draft',
        UpdateVisitRequest(
          visitDate: DateTime(2026, 2, 5, 10, 0),
          temperature: 37.0,
        ),
      );

      expect(visit.id, equals('vis_draft'));
      expect(visit.status, equals(VisitStatus.uncommitted));
      expect(lastCapturedRequest?.method, equals('PATCH'));
      expect(lastCapturedRequest?.path, equals('/api/v1/visits/vis_draft'));
      expect(
        (lastCapturedRequest?.data as Map)['visitDate'],
        equals('2026-02-05T00:00:00.000Z'),
      );
    });

    test('commitVisit issues POST /commit to finalize visit', () async {
      apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        lastCapturedRequest = options;
        return jsonResponse(
          sampleVisitJson(id: 'vis_draft', status: 'COMMITTED'),
          200,
        );
      });

      final visit = await repository.commitVisit('vis_draft');
      expect(visit.id, equals('vis_draft'));
      expect(visit.isCommitted, isTrue);
      expect(lastCapturedRequest?.method, equals('POST'));
      expect(
        lastCapturedRequest?.path,
        equals('/api/v1/visits/vis_draft/commit'),
      );
    });

    test('throws AppException on Dio 404 or 400', () async {
      apiClient.dio.httpClientAdapter = FakeHttpClientAdapter((options) async {
        return jsonResponse({
          'error': {'code': 'NOT_FOUND', 'message': 'Visit not found'},
        }, 404);
      });

      expect(
        () => repository.getVisit('vis_missing'),
        throwsA(isA<AppException>()),
      );
    });
  });

  group('MockVisitsRepository in-memory behavior', () {
    late MockVisitsRepository mockRepo;

    setUp(() {
      mockRepo = MockVisitsRepository();
    });

    test('creates visit, supports draft, updates draft, and commits', () async {
      final req = CreateVisitRequest(
        childId: 'ch_mock_1',
        facilityId: 'fac_1',
        visitDate: DateTime.parse('2026-03-01T09:00:00.000Z'),
        commit: false, // Draft
        temperature: 36.5,
      );

      final created = await mockRepo.createVisit(
        req,
        idempotencyKey: 'idemp_mock_1',
      );
      expect(created.isDraft, isTrue);
      expect(created.status, equals(VisitStatus.uncommitted));
      expect(created.idempotencyKey, equals('idemp_mock_1'));

      // Re-post with same idempotencyKey returns exact same visit
      final replayed = await mockRepo.createVisit(
        req,
        idempotencyKey: 'idemp_mock_1',
      );
      expect(replayed.id, equals(created.id));

      // Update draft
      final updated = await mockRepo.updateVisit(
        created.id,
        const UpdateVisitRequest(temperature: 37.2),
      );
      expect(updated.temperature, equals(37.2));
      expect(updated.isDraft, isTrue);

      // Commit draft
      final committed = await mockRepo.commitVisit(created.id);
      expect(committed.isCommitted, isTrue);
      expect(committed.status, equals(VisitStatus.committed));

      // Committing already committed visit throws AppException with English message
      expect(
        () => mockRepo.commitVisit(created.id),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            equals('Visit is already committed'),
          ),
        ),
      );

      // Updating committed visit throws AppException with English message
      expect(
        () => mockRepo.updateVisit(
          created.id,
          const UpdateVisitRequest(temperature: 36.8),
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            equals('Visit is already committed and cannot be modified'),
          ),
        ),
      );

      // Not found checks
      expect(
        () => mockRepo.getVisit('non_existent'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            equals('Visit not found'),
          ),
        ),
      );
      expect(
        () => mockRepo.commitVisit('non_existent'),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            equals('Visit not found'),
          ),
        ),
      );
      expect(
        () => mockRepo.updateVisit(
          'non_existent',
          const UpdateVisitRequest(temperature: 36.8),
        ),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            equals('Visit not found'),
          ),
        ),
      );
    });
  });
}
