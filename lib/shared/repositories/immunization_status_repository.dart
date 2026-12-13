import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_executor.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/sync/offline_read_helper.dart';
import '../../core/utils/date_utils.dart';
import '../models/immunization_status.dart';

/// Repository for calculating live immunization status.
class ImmunizationStatusRepository {
  ImmunizationStatusRepository({
    this.apiClient,
    this._db,
    this._isEffectivelyOnline,
    this._onServingCached,
    this._onCachedFetchedAt,
  });

  final ApiClient? apiClient;
  final AppDatabase? _db;
  final bool Function()? _isEffectivelyOnline;
  final void Function(bool)? _onServingCached;
  final void Function(DateTime?)? _onCachedFetchedAt;

  bool get _online => _isEffectivelyOnline?.call() ?? true;
  static String _cacheKey(String childId) => 'immunization_status_$childId';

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
    if (!_online && _db != null) {
      return _getStatusFromCache(childId);
    }
    try {
      final queryParams = <String, dynamic>{
        if (asOf != null) 'asOf': toUtcMidnightIsoString(asOf),
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childImmunizationStatusEndpoint(childId),
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      _onServingCached?.call(false);
      _onCachedFetchedAt?.call(null);
      if (_db != null) {
        await _db
            .into(_db.readCache)
            .insertOnConflictUpdate(
              ReadCacheCompanion.insert(
                cacheKey: _cacheKey(childId),
                payloadJson: jsonEncode(data),
                fetchedAt: DateTime.now(),
              ),
            );
      }
      return ImmunizationStatus.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        return _getStatusFromCache(childId);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  Future<ImmunizationStatus> _getStatusFromCache(String childId) async {
    final row = await (_db!.select(
      _db.readCache,
    )..where((t) => t.cacheKey.equals(_cacheKey(childId)))).getSingleOrNull();
    if (row == null) {
      throw const AppException(
        'Available when online',
        code: AppErrorCode.networkError,
      );
    }
    _onServingCached?.call(true);
    _onCachedFetchedAt?.call(row.fetchedAt);
    return ImmunizationStatus.fromJson(
      jsonDecode(row.payloadJson) as Map<String, dynamic>,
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
        db: ref.watch(appDatabaseProvider),
        isEffectivelyOnline: () =>
            ref.read(connectivityProvider).isEffectivelyOnline,
        onServingCached: (v) =>
            ref.read(servingCachedDataProvider.notifier).setServingCached(v),
        onCachedFetchedAt: (dt) =>
            ref.read(cachedDataFetchedAtProvider.notifier).setFetchedAt(dt),
      );
    });
