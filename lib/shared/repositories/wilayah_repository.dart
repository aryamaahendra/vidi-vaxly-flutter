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
import '../models/catalogs.dart';
import '../models/wilayah.dart';

/// Repository for querying 4-tier Indonesian regional Wilayah records.
class WilayahRepository {
  WilayahRepository({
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

  /// Lists regional Wilayah entries via `GET /api/v1/wilayah`.
  Future<PaginatedList<Wilayah>> getWilayah({
    int page = 1,
    int pageSize = 15,
    WilayahLevel? level,
    String? parentId,
    String? search,
  }) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getWilayahFromDb(
        page: page,
        pageSize: pageSize,
        level: level,
        parentId: parentId,
        search: search,
      );
    }
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (level != null) 'level': level.toWire(),
        if (parentId != null && parentId.isNotEmpty) 'parentId': parentId,
        if (search != null && search.isNotEmpty) 'search': search,
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.wilayahEndpoint,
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
              ?.map((w) => Wilayah.fromJson(w as Map<String, dynamic>))
              .toList() ??
          const [];

      _onServingCached?.call(false);
      return PaginatedList<Wilayah>(
        items: items,
        total: (data['total'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getWilayahFromDb(
          page: page,
          pageSize: pageSize,
          level: level,
          parentId: parentId,
          search: search,
        );
      }
      throw AppException.fromDio(e, notFoundMessage: 'Wilayah not found');
    }
  }

  Future<PaginatedList<Wilayah>> _getWilayahFromDb({
    required int page,
    required int pageSize,
    WilayahLevel? level,
    String? parentId,
    String? search,
  }) async {
    final rows = await _db!.select(_db.cachedWilayah).get();
    var items = rows
        .map(
          (r) =>
              Wilayah.fromJson(jsonDecode(r.rawJson) as Map<String, dynamic>),
        )
        .toList();
    if (level != null) {
      items = items.where((w) => w.level == level).toList();
    }
    if (parentId != null && parentId.isNotEmpty) {
      items = items.where((w) => w.parentId == parentId).toList();
    }
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      items = items
          .where(
            (w) =>
                w.name.toLowerCase().contains(q) ||
                w.code.toLowerCase().contains(q),
          )
          .toList();
    }
    final start = (page - 1) * pageSize;
    final paged = start >= items.length
        ? <Wilayah>[]
        : items.skip(start).take(pageSize).toList();
    return PaginatedList<Wilayah>(
      items: paged,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: (items.length / pageSize).ceil().clamp(1, 9999),
    );
  }
}

/// Simulated mock implementation of [WilayahRepository] for offline demo mode.
class MockWilayahRepository extends WilayahRepository {
  MockWilayahRepository() : super();

  static final defaultWilayahList = [
    // Provinsi
    const Wilayah(
      id: 'wil_prov_sulteng',
      level: WilayahLevel.provinsi,
      code: '72',
      name: 'SULAWESI TENGAH',
    ),
    // Kabupaten/Kota
    const Wilayah(
      id: 'wil_kab_sigi',
      level: WilayahLevel.kabupatenKota,
      code: '72.10',
      name: 'KABUPATEN SIGI',
      parentId: 'wil_prov_sulteng',
      parent: WilayahParent(
        id: 'wil_prov_sulteng',
        name: 'SULAWESI TENGAH',
        level: WilayahLevel.provinsi,
      ),
    ),
    const Wilayah(
      id: 'wil_kota_palu',
      level: WilayahLevel.kabupatenKota,
      code: '72.71',
      name: 'KOTA PALU',
      parentId: 'wil_prov_sulteng',
      parent: WilayahParent(
        id: 'wil_prov_sulteng',
        name: 'SULAWESI TENGAH',
        level: WilayahLevel.provinsi,
      ),
    ),
    // Kecamatan
    const Wilayah(
      id: 'wil_kec_dolo',
      level: WilayahLevel.kecamatan,
      code: '72.10.12',
      name: 'KECAMATAN DOLO',
      parentId: 'wil_kab_sigi',
      parent: WilayahParent(
        id: 'wil_kab_sigi',
        name: 'KABUPATEN SIGI',
        level: WilayahLevel.kabupatenKota,
        parentId: 'wil_prov_sulteng',
        parent: WilayahParent(
          id: 'wil_prov_sulteng',
          name: 'SULAWESI TENGAH',
          level: WilayahLevel.provinsi,
        ),
      ),
    ),
    // Desa/Kelurahan
    const Wilayah(
      id: 'wil_desa_kabobona',
      level: WilayahLevel.desaKelurahan,
      code: '72.10.12.2011',
      name: 'KABOBONA',
      parentId: 'wil_kec_dolo',
      parent: WilayahParent(
        id: 'wil_kec_dolo',
        name: 'KECAMATAN DOLO',
        level: WilayahLevel.kecamatan,
        parentId: 'wil_kab_sigi',
        parent: WilayahParent(
          id: 'wil_kab_sigi',
          name: 'KABUPATEN SIGI',
          level: WilayahLevel.kabupatenKota,
          parentId: 'wil_prov_sulteng',
          parent: WilayahParent(
            id: 'wil_prov_sulteng',
            name: 'SULAWESI TENGAH',
            level: WilayahLevel.provinsi,
          ),
        ),
      ),
    ),
    const Wilayah(
      id: 'wil_desa_kotarindau',
      level: WilayahLevel.desaKelurahan,
      code: '72.10.12.2001',
      name: 'KOTARINDAU',
      parentId: 'wil_kec_dolo',
      parent: WilayahParent(
        id: 'wil_kec_dolo',
        name: 'KECAMATAN DOLO',
        level: WilayahLevel.kecamatan,
        parentId: 'wil_kab_sigi',
        parent: WilayahParent(
          id: 'wil_kab_sigi',
          name: 'KABUPATEN SIGI',
          level: WilayahLevel.kabupatenKota,
          parentId: 'wil_prov_sulteng',
          parent: WilayahParent(
            id: 'wil_prov_sulteng',
            name: 'SULAWESI TENGAH',
            level: WilayahLevel.provinsi,
          ),
        ),
      ),
    ),
  ];

  @override
  Future<PaginatedList<Wilayah>> getWilayah({
    int page = 1,
    int pageSize = 15,
    WilayahLevel? level,
    String? parentId,
    String? search,
  }) async {
    var items = defaultWilayahList;
    if (level != null) {
      items = items.where((w) => w.level == level).toList();
    }
    if (parentId != null && parentId.isNotEmpty) {
      items = items.where((w) => w.parentId == parentId).toList();
    }
    if (search != null && search.isNotEmpty) {
      final query = search.toLowerCase();
      items = items
          .where(
            (w) =>
                w.name.toLowerCase().contains(query) ||
                w.code.toLowerCase().contains(query),
          )
          .toList();
    }

    final start = (page - 1) * pageSize;
    final pagedItems = start >= items.length
        ? <Wilayah>[]
        : items.skip(start).take(pageSize).toList();

    return PaginatedList(
      items: pagedItems,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: (items.length / pageSize).ceil().clamp(1, 9999),
    );
  }
}

/// Provider for [WilayahRepository].
final wilayahRepositoryProvider = Provider<WilayahRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockWilayahRepository();
  }
  return WilayahRepository(
    apiClient: ref.watch(apiClientProvider),
    db: ref.watch(appDatabaseProvider),
    isEffectivelyOnline: () =>
        ref.read(connectivityProvider).isEffectivelyOnline,
    onServingCached: (serving) =>
        ref.read(servingCachedDataProvider.notifier).setServingCached(serving),
  );
});
