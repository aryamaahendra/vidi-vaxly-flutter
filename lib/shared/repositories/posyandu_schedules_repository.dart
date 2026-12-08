import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/posyandu_schedule.dart';
import 'mocks/mock_posyandu_schedules_repository.dart';
export 'mocks/mock_posyandu_schedules_repository.dart';

/// Repository handling Posyandu Schedules (`GET /api/v1/posyandu-schedules`).
class PosyanduSchedulesRepository {
  PosyanduSchedulesRepository({this.apiClient});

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

  /// Lists paginated Posyandu Schedules.
  ///
  /// Conforms strictly to OpenAPI v1.1.0 parameters:
  /// `page`, `pageSize`, `status`, `mySchedules`, `facilityId`, `search`.
  Future<PaginatedPosyanduSchedules> getSchedules({
    int page = 1,
    int pageSize = 15,
    PosyanduScheduleQueryStatus? status,
    bool? mySchedules,
    String? facilityId,
    String? search,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (status != null) 'status': status.toWire(),
        ...?mySchedules == null ? null : {'mySchedules': mySchedules},
        if (facilityId != null && facilityId.trim().isNotEmpty)
          'facilityId': facilityId.trim(),
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      };

      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.posyanduSchedulesEndpoint,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      return PaginatedPosyanduSchedules.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// Fetches a single Posyandu Schedule with complete details (`GET /api/v1/posyandu-schedules/{id}`).
  Future<PosyanduScheduleDetail> getSchedule(String id) async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.posyanduScheduleDetailEndpoint(id),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Schedule not found',
          code: AppErrorCode.notFound,
        );
      }

      return PosyanduScheduleDetail.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

/// Simulated mock implementation of [PosyanduSchedulesRepository] for offline demo mode (`USE_MOCK_AUTH=true`).
final posyanduSchedulesRepositoryProvider =
    Provider<PosyanduSchedulesRepository>((ref) {
      if (AppConfig.useMockAuth) {
        return MockPosyanduSchedulesRepository();
      }
      return PosyanduSchedulesRepository(
        apiClient: ref.watch(apiClientProvider),
      );
    });
