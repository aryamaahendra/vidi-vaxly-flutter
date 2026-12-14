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
import '../models/child_guardian.dart';
import '../models/overdue.dart';
import 'mocks/mock_overdue_repository.dart';
export 'mocks/mock_overdue_repository.dart';

/// Repository handling Overdue outreach roster (`GET /api/v1/immunizations/overdue`).
///
/// Per ADR 0012, if [facilityId] is omitted (or empty/null), the backend defaults
/// to filtering across the union of all facilities assigned to the authenticated user.
class OverdueRepository {
  OverdueRepository({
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

  String _buildCacheKey({
    required int page,
    required int pageSize,
    String? search,
    String? facilityId,
    String? wilayahId,
    String? vaccineName,
    OverdueRange? overdueRange,
    ChildSex? sex,
    DateTime? asOf,
  }) {
    final parts = <String>[
      'p=$page',
      'ps=$pageSize',
      's=${search?.trim() ?? ''}',
      'f=${facilityId?.trim() ?? ''}',
      'w=${wilayahId?.trim() ?? ''}',
      'v=${vaccineName?.trim() ?? ''}',
      'r=${overdueRange?.toWire() ?? ''}',
      'sex=${sex?.toWire() ?? ''}',
      'asOf=${asOf != null ? toUtcMidnightIsoString(asOf) : ''}',
    ];
    return 'overdue_list_${parts.join('&')}';
  }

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

  /// Lists paginated overdue children for outreach.
  ///
  /// Calls `GET /api/v1/immunizations/overdue`.
  /// Omits unset, null, or empty filters so the backend defaults to the
  /// user's assigned-facility union per ADR 0012.
  Future<OverdueListResponse> getOverdue({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? facilityId,
    String? wilayahId,
    String? vaccineName,
    OverdueRange? overdueRange,
    ChildSex? sex,
    DateTime? asOf,
  }) async {
    final cacheKey = _buildCacheKey(
      page: page,
      pageSize: pageSize,
      search: search,
      facilityId: facilityId,
      wilayahId: wilayahId,
      vaccineName: vaccineName,
      overdueRange: overdueRange,
      sex: sex,
      asOf: asOf,
    );
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (facilityId != null && facilityId.trim().isNotEmpty)
          'facilityId': facilityId.trim(),
        if (wilayahId != null && wilayahId.trim().isNotEmpty)
          'wilayahId': wilayahId.trim(),
        if (vaccineName != null && vaccineName.trim().isNotEmpty)
          'vaccineName': vaccineName.trim(),
        if (overdueRange != null) 'overdueRange': overdueRange.toWire(),
        if (sex != null) 'sex': sex.toWire(),
        if (asOf != null) 'asOf': toUtcMidnightIsoString(asOf),
      };

      if (!_online && _db != null) {
        return await _getOverdueFromCache(cacheKey);
      }
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.overdueImmunizationsEndpoint,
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
        await upsertReadCache(_db, cacheKey: cacheKey, payload: data);
      }
      return OverdueListResponse.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        return _getOverdueFromCache(cacheKey);
      }
      throw AppException.fromDio(e);
    }
  }

  Future<OverdueListResponse> _getOverdueFromCache(String cacheKey) async {
    final cached = await lookupReadCache(_db!, cacheKey: cacheKey);
    if (cached == null) {
      throw const AppException(
        'Available when online',
        code: AppErrorCode.networkError,
      );
    }
    _onServingCached?.call(true);
    _onCachedFetchedAt?.call(cached.fetchedAt);
    return OverdueListResponse.fromJson(cached.payload);
  }
}

/// Simulated mock implementation of [OverdueRepository] for offline demo mode (`USE_MOCK_AUTH=true`).
final overdueRepositoryProvider = Provider<OverdueRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockOverdueRepository();
  }
  return OverdueRepository(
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
