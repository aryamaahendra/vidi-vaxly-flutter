import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_executor.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/sync/offline_read_helper.dart';
import '../models/catalogs.dart';
import '../models/facility.dart';
import '../models/user.dart';

/// Repository for querying health facilities.
class FacilityRepository {
  FacilityRepository({
    this.apiClient,
    this._db,
    this._isEffectivelyOnline,
    this._onServingCached,
    this._assignedFacilityIds,
  });

  final ApiClient? apiClient;
  final AppDatabase? _db;
  final bool Function()? _isEffectivelyOnline;
  final void Function(bool)? _onServingCached;
  final Set<String> Function()? _assignedFacilityIds;

  static const _myFacilitiesCacheKey = 'my_facilities';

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

  /// Fetches facilities assigned to current worker via `GET /api/v1/facilities/my`.
  Future<List<Facility>> getMyFacilities() async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getMyFacilitiesFromDb();
    }
    try {
      final response = await _client.dio.get<List<dynamic>>(
        AppConfig.myFacilitiesEndpoint,
      );
      final data = response.data;
      if (data == null) return const [];

      if (_db != null) {
        await upsertReadCache(
          _db,
          cacheKey: _myFacilitiesCacheKey,
          payload: {'items': data},
        );
      }
      _onServingCached?.call(false);
      return data
          .map((f) => Facility.fromJson(f as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getMyFacilitiesFromDb();
      }
      throw AppException.fromDio(e, notFoundMessage: 'Facility not found');
    }
  }

  /// Fetches paginated health facilities via `GET /api/v1/facilities`.
  Future<PaginatedList<Facility>> getFacilities({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? wilayahId,
    FacilityType? type,
    String? sortBy,
    String? sortOrder,
  }) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getFacilitiesFromDb(
        page: page,
        pageSize: pageSize,
        search: search,
        wilayahId: wilayahId,
        type: type,
      );
    }
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.isNotEmpty) 'search': search,
        if (wilayahId != null && wilayahId.isNotEmpty) 'wilayahId': wilayahId,
        if (type != null) 'type': type.toWire(),
        if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        if (sortOrder != null && sortOrder.isNotEmpty) 'sortOrder': sortOrder,
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.facilitiesEndpoint,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      final items =
          (data['items'] as List<dynamic>?)
              ?.map((f) => Facility.fromJson(f as Map<String, dynamic>))
              .toList() ??
          const [];

      _onServingCached?.call(false);
      return PaginatedList<Facility>(
        items: items,
        total: (data['total'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getFacilitiesFromDb(
          page: page,
          pageSize: pageSize,
          search: search,
          wilayahId: wilayahId,
          type: type,
        );
      }
      throw AppException.fromDio(e, notFoundMessage: 'Facility not found');
    }
  }

  Future<List<Facility>> _getMyFacilitiesFromDb() async {
    final assignedIds = _assignedFacilityIds?.call();
    if (assignedIds != null && assignedIds.isNotEmpty) {
      final all = await _getAllFacilitiesFromDb();
      final filtered = all.where((f) => assignedIds.contains(f.id)).toList();
      if (filtered.isNotEmpty) return filtered;
    }
    final cached = await lookupReadCache(_db!, cacheKey: _myFacilitiesCacheKey);
    if (cached != null) {
      final items = cached.payload['items'];
      if (items is List<dynamic>) {
        return items
            .whereType<Map<String, dynamic>>()
            .map(Facility.fromJson)
            .toList();
      }
    }
    if (assignedIds != null) {
      final all = await _getAllFacilitiesFromDb();
      return all.where((f) => assignedIds.contains(f.id)).toList();
    }
    return _getAllFacilitiesFromDb();
  }

  Future<List<Facility>> _getAllFacilitiesFromDb() async {
    final rows = await _db!.select(_db.cachedFacilities).get();
    return rows
        .map(
          (r) =>
              Facility.fromJson(jsonDecode(r.rawJson) as Map<String, dynamic>),
        )
        .toList();
  }

  Future<PaginatedList<Facility>> _getFacilitiesFromDb({
    required int page,
    required int pageSize,
    String? search,
    String? wilayahId,
    FacilityType? type,
  }) async {
    var items = await _getAllFacilitiesFromDb();
    if (wilayahId != null && wilayahId.isNotEmpty) {
      items = items.where((f) => f.wilayahId == wilayahId).toList();
    }
    if (type != null) {
      items = items.where((f) => f.type == type).toList();
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      items = items
          .where(
            (f) =>
                f.name.toLowerCase().contains(q) ||
                (f.code?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }
    final start = (page - 1) * pageSize;
    final paged = start >= items.length
        ? <Facility>[]
        : items.skip(start).take(pageSize).toList();
    return PaginatedList<Facility>(
      items: paged,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: (items.length / pageSize).ceil().clamp(1, 9999),
    );
  }
}

/// Simulated mock implementation of [FacilityRepository] for offline demo mode.
class MockFacilityRepository extends FacilityRepository {
  MockFacilityRepository() : super();

  static final defaultFacilities = [
    const Facility(
      id: 'fac_posyandu_melati',
      name: 'Posyandu Melati',
      type: FacilityType.posyandu,
      address: 'Jl. Mawar No. 12, Kabobona',
      code: 'POS-001',
      wilayahId: 'wil_kabobona',
      wilayah: FacilityWilayahSummary(
        id: 'wil_kabobona',
        code: '72.01.01.2001',
        name: 'Kabobona',
        level: 'DESA_KELURAHAN',
      ),
      active: true,
    ),
    const Facility(
      id: 'fac_posyandu_mawar',
      name: 'Posyandu Mawar',
      type: FacilityType.posyandu,
      address: 'Jl. Melati No. 4, Kabobona',
      code: 'POS-002',
      wilayahId: 'wil_kabobona',
      wilayah: FacilityWilayahSummary(
        id: 'wil_kabobona',
        code: '72.01.01.2001',
        name: 'Kabobona',
        level: 'DESA_KELURAHAN',
      ),
      active: true,
    ),
    const Facility(
      id: 'fac_puskesmas_dolo',
      name: 'Puskesmas Dolo',
      type: FacilityType.puskesmas,
      address: 'Jl. Poros Palu-Kulawi KM 15',
      code: 'PUSK-001',
      wilayahId: 'wil_kec_dolo',
      wilayah: FacilityWilayahSummary(
        id: 'wil_kec_dolo',
        code: '72.01.01',
        name: 'Kecamatan Dolo',
        level: 'KECAMATAN',
      ),
      active: true,
    ),
  ];

  @override
  Future<List<Facility>> getMyFacilities() async {
    return defaultFacilities;
  }

  @override
  Future<PaginatedList<Facility>> getFacilities({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? wilayahId,
    FacilityType? type,
    String? sortBy,
    String? sortOrder,
  }) async {
    var items = defaultFacilities;
    if (wilayahId != null && wilayahId.isNotEmpty) {
      items = items.where((f) => f.wilayahId == wilayahId).toList();
    }
    if (type != null) {
      items = items.where((f) => f.type == type).toList();
    }
    if (search != null && search.isNotEmpty) {
      final query = search.toLowerCase();
      items = items
          .where(
            (f) =>
                f.name.toLowerCase().contains(query) ||
                (f.code?.toLowerCase().contains(query) ?? false),
          )
          .toList();
    }

    return PaginatedList(
      items: items,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: 1,
    );
  }
}

/// Provider for [FacilityRepository].
final facilityRepositoryProvider = Provider<FacilityRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockFacilityRepository();
  }
  return FacilityRepository(
    apiClient: ref.watch(apiClientProvider),
    db: ref.watch(appDatabaseProvider),
    isEffectivelyOnline: () =>
        ref.read(connectivityProvider).isEffectivelyOnline,
    onServingCached: (serving) =>
        ref.read(servingCachedDataProvider.notifier).setServingCached(serving),
    assignedFacilityIds: () {
      final session = ref.read(sessionProvider);
      if (session is SessionAuthenticated) {
        return session.user.facilities.map((f) => f.id).toSet();
      }
      return const <String>{};
    },
  );
});
