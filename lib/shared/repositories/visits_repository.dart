import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/create_visit_request.dart';
import '../models/update_visit_request.dart';
import '../models/visit.dart';
import 'mocks/mock_visits_repository.dart';
export 'mocks/mock_visits_repository.dart';

/// Repository for clinical visit encounters, idempotency retry, draft lifecycle,
/// and growth measurement retrieval.
class VisitsRepository {
  VisitsRepository({this.apiClient});

  final ApiClient? apiClient;

  ApiClient get _client {
    final client = apiClient;
    if (client == null) {
      throw const AppException(
        'Network client unavailable',
        code: AppErrorCode.internalError,
      );
    }
    return client;
  }

  /// Submits an atomic clinical visit encounter via `POST /api/v1/visits`.
  ///
  /// Sends [idempotencyKey] in the `Idempotency-Key` HTTP header.
  /// Treats both `201 Created` and `200 OK` (idempotent replay) as successful.
  Future<Visit> createVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitsEndpoint,
        data: request.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// Lists clinical visit encounters for a child via `GET /api/v1/visits?childId=...`.
  Future<List<Visit>> getVisits({required String childId}) async {
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitsEndpoint,
        queryParameters: {'childId': childId},
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is List<dynamic>) {
        return parsed
            .map((e) => Visit.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  /// Loads a single visit encounter by ID via `GET /api/v1/visits/{id}`.
  Future<Visit> getVisit(String id) async {
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitDetailEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Updates an UNCOMMITTED draft visit encounter via `PATCH /api/v1/visits/{id}`.
  Future<Visit> updateVisit(String id, UpdateVisitRequest request) async {
    try {
      final response = await _client.dio.patch<dynamic>(
        AppConfig.visitDetailEndpoint(id),
        data: request.toJson(),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Finalizes an UNCOMMITTED draft visit into COMMITTED via `POST /api/v1/visits/{id}/commit`.
  Future<Visit> commitVisit(String id) async {
    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitCommitEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }
}

/// Simulated mock implementation of [VisitsRepository] for offline / mock auth mode.
final visitsRepositoryProvider = Provider<VisitsRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockVisitsRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return VisitsRepository(apiClient: apiClient);
});
