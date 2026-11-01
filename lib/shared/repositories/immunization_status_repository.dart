import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/immunization_status.dart';

/// Repository for calculating live immunization status.
class ImmunizationStatusRepository {
  ImmunizationStatusRepository({this.apiClient});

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

  /// Calculates child immunization status via `GET /api/v1/immunizations/status/{childId}`.
  ///
  /// Supports optional [asOf] evaluation anchor timestamp.
  Future<ImmunizationStatus> getStatus(String childId, {DateTime? asOf}) async {
    try {
      final queryParams = <String, dynamic>{
        if (asOf != null) 'asOf': asOf.toIso8601String(),
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/api/v1/immunizations/status/$childId',
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      return ImmunizationStatus.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  AppException _mapDioException(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const AppException(
        'No internet connection. Please check your network and try again.',
        code: AppErrorCode.networkError,
      );
    }

    final statusCode = e.response?.statusCode;
    final data = e.response?.data;

    if (data is Map<String, dynamic>) {
      return AppException.fromApiV1Error(data, statusCode: statusCode);
    }

    if (statusCode == 401) {
      return const AppException(
        'Unauthorized access',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    if (statusCode == 403) {
      return const AppException(
        'Access denied',
        code: AppErrorCode.forbidden,
        statusCode: 403,
      );
    }

    if (statusCode == 404) {
      return const AppException(
        'Child not found',
        code: AppErrorCode.notFound,
        statusCode: 404,
      );
    }

    if (statusCode != null && statusCode >= 500) {
      return AppException(
        'Server error. Please try again later.',
        code: AppErrorCode.internalError,
        statusCode: statusCode,
      );
    }

    return AppException(
      'Something went wrong. Please try again.',
      statusCode: statusCode,
    );
  }
}

/// Simulated mock implementation of [ImmunizationStatusRepository] for offline demo mode.
class MockImmunizationStatusRepository extends ImmunizationStatusRepository {
  MockImmunizationStatusRepository() : super();

  @override
  Future<ImmunizationStatus> getStatus(String childId, {DateTime? asOf}) async {
    final evalDate = asOf ?? DateTime.now();

    return ImmunizationStatus(
      childId: childId,
      childOverallStatus: ChildOverallStatus.upToDate,
      seriesCompletion: const SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 2,
      ),
      vaccines: [
        VaccineStatusResult(
          vaccineId: 'vac_hb0',
          vaccineName: 'Hepatitis B (HB-0)',
          totalDoses: 1,
          administeredDoses: 1,
          isComplete: true,
          doses: [
            DoseStatusResult(
              vaccineId: 'vac_hb0',
              vaccineName: 'Hepatitis B (HB-0)',
              doseNumber: 1,
              status: DoseStatus.administered,
              recommendedAgeMonths: 0,
              dueDate: evalDate.subtract(const Duration(days: 60)),
              administeredDate: evalDate.subtract(const Duration(days: 59)),
            ),
          ],
        ),
        VaccineStatusResult(
          vaccineId: 'vac_bcg',
          vaccineName: 'BCG',
          totalDoses: 1,
          administeredDoses: 1,
          isComplete: true,
          doses: [
            DoseStatusResult(
              vaccineId: 'vac_bcg',
              vaccineName: 'BCG',
              doseNumber: 1,
              status: DoseStatus.administered,
              recommendedAgeMonths: 1,
              dueDate: evalDate.subtract(const Duration(days: 30)),
              administeredDate: evalDate.subtract(const Duration(days: 28)),
            ),
          ],
        ),
        VaccineStatusResult(
          vaccineId: 'vac_polio',
          vaccineName: 'Polio (bOPV)',
          totalDoses: 4,
          administeredDoses: 1,
          isComplete: false,
          doses: [
            DoseStatusResult(
              vaccineId: 'vac_polio',
              vaccineName: 'Polio (bOPV)',
              doseNumber: 1,
              status: DoseStatus.administered,
              recommendedAgeMonths: 1,
              dueDate: evalDate.subtract(const Duration(days: 30)),
              administeredDate: evalDate.subtract(const Duration(days: 28)),
            ),
            DoseStatusResult(
              vaccineId: 'vac_polio',
              vaccineName: 'Polio (bOPV)',
              doseNumber: 2,
              status: DoseStatus.notYetDue,
              recommendedAgeMonths: 2,
              dueDate: evalDate.add(const Duration(days: 5)),
            ),
          ],
        ),
      ],
      nextDueDoses: [
        DoseStatusResult(
          vaccineId: 'vac_polio',
          vaccineName: 'Polio (bOPV)',
          doseNumber: 2,
          status: DoseStatus.notYetDue,
          recommendedAgeMonths: 2,
          dueDate: evalDate.add(const Duration(days: 5)),
        ),
      ],
      overdueDoses: const [],
    );
  }
}

/// Provider for [ImmunizationStatusRepository].
final immunizationStatusRepositoryProvider =
    Provider<ImmunizationStatusRepository>((ref) {
      if (AppConfig.useMockAuth) {
        return MockImmunizationStatusRepository();
      }
      return ImmunizationStatusRepository(
        apiClient: ref.watch(apiClientProvider),
      );
    });
