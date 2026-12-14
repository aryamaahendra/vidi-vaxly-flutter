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
import '../models/posyandu_schedule.dart';
import 'mocks/mock_posyandu_schedules_repository.dart';
export 'mocks/mock_posyandu_schedules_repository.dart';

/// Repository handling Posyandu Schedules (`GET /api/v1/posyandu-schedules`).
class PosyanduSchedulesRepository {
  PosyanduSchedulesRepository({
    this.apiClient,
    this._db,
    this._isEffectivelyOnline,
    this._onServingCached,
  });

  final ApiClient? apiClient;
  final AppDatabase? _db;
  final bool Function()? _isEffectivelyOnline;
  final void Function(bool)? _onServingCached;

  bool get _online => _isEffectivelyOnline?.call() ?? true;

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
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getSchedulesFromDb(
        page: page,
        pageSize: pageSize,
        facilityId: facilityId,
        status: status,
        search: search,
      );
    }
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

      _onServingCached?.call(false);
      return PaginatedPosyanduSchedules.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getSchedulesFromDb(
          page: page,
          pageSize: pageSize,
          facilityId: facilityId,
          status: status,
          search: search,
        );
      }
      throw AppException.fromDio(e);
    }
  }

  Future<PaginatedPosyanduSchedules> _getSchedulesFromDb({
    required int page,
    required int pageSize,
    String? facilityId,
    PosyanduScheduleQueryStatus? status,
    String? search,
  }) async {
    final rows = await _db!.select(_db.cachedPosyanduSchedules).get();
    final query = search?.trim().toLowerCase() ?? '';
    final filtered = <PosyanduScheduleListItem>[];
    for (final r in rows) {
      if (facilityId != null &&
          facilityId.trim().isNotEmpty &&
          r.facilityId != facilityId.trim()) {
        continue;
      }
      if (status != null &&
          status != PosyanduScheduleQueryStatus.all &&
          r.status != status.toWire()) {
        continue;
      }
      final rawMap = jsonDecode(r.rawJson) as Map<String, dynamic>;
      if (query.isNotEmpty) {
        final title = (rawMap['title'] as String? ?? '').toLowerCase();
        final facilityName = (rawMap['facilityName'] as String? ?? '')
            .toLowerCase();
        final wilayahName = (rawMap['wilayahName'] as String? ?? '')
            .toLowerCase();
        if (!title.contains(query) &&
            !facilityName.contains(query) &&
            !wilayahName.contains(query)) {
          continue;
        }
      }
      filtered.add(PosyanduScheduleListItem.fromJson(rawMap));
    }

    final start = ((page - 1) * pageSize).clamp(0, filtered.length);
    final end = (start + pageSize).clamp(0, filtered.length);
    final totalPages = filtered.isEmpty
        ? 1
        : (filtered.length / pageSize).ceil();
    return PaginatedPosyanduSchedules(
      items: filtered.sublist(start, end),
      total: filtered.length,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
    );
  }

  /// Fetches a single Posyandu Schedule with complete details (`GET /api/v1/posyandu-schedules/{id}`).
  Future<PosyanduScheduleDetail> getSchedule(String id) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getScheduleFromDb(id);
    }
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

      if (_db != null) {
        await upsertReadCache(
          _db,
          cacheKey: 'schedule_detail_$id',
          payload: data,
        );
      }
      _onServingCached?.call(false);
      return PosyanduScheduleDetail.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getScheduleFromDb(id);
      }
      throw AppException.fromDio(e);
    }
  }

  Future<PosyanduScheduleDetail> _getScheduleFromDb(String id) async {
    final cachedDetail = await lookupReadCache(
      _db!,
      cacheKey: 'schedule_detail_$id',
    );
    if (cachedDetail != null) {
      return PosyanduScheduleDetail.fromJson(cachedDetail.payload);
    }
    final row = await (_db.select(
      _db.cachedPosyanduSchedules,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) {
      throw const AppException(
        'Schedule not found in offline cache',
        code: AppErrorCode.notFound,
      );
    }
    return PosyanduScheduleDetail.fromJson(
      jsonDecode(row.rawJson) as Map<String, dynamic>,
    );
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
        db: ref.watch(appDatabaseProvider),
        isEffectivelyOnline: () =>
            ref.read(connectivityProvider).isEffectivelyOnline,
        onServingCached: (v) =>
            ref.read(servingCachedDataProvider.notifier).setServingCached(v),
      );
    });
