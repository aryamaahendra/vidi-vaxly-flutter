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

/// Repository for fetching session-cached reference catalogs.
class CatalogsRepository {
  CatalogsRepository({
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

  /// Fetches combined reference catalogs via `GET /api/v1/meta/catalogs`.
  Future<Catalogs> getCatalogs() async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getCatalogsFromDb();
    }
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.catalogsEndpoint,
      );
      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }
      _onServingCached?.call(false);
      return Catalogs.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getCatalogsFromDb();
      }
      throw AppException.fromDio(e);
    }
  }

  /// Fetches paginated vaccines via `GET /api/v1/vaccines`.
  Future<PaginatedList<Vaccine>> getVaccines({
    int page = 1,
    int pageSize = 50,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getVaccinesFromDb(page: page, pageSize: pageSize, search: search);
    }
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        if (sortOrder != null && sortOrder.isNotEmpty) 'sortOrder': sortOrder,
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.vaccinesEndpoint,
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
              ?.map((v) => Vaccine.fromJson(v as Map<String, dynamic>))
              .toList() ??
          const [];

      _onServingCached?.call(false);
      return PaginatedList<Vaccine>(
        items: items,
        total: (data['total'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getVaccinesFromDb(
          page: page,
          pageSize: pageSize,
          search: search,
        );
      }
      throw AppException.fromDio(e);
    }
  }

  /// Fetches paginated reaction types via `GET /api/v1/reaction-types`.
  Future<PaginatedList<ReactionType>> getReactionTypes({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getReactionTypesFromDb(
        page: page,
        pageSize: pageSize,
        search: search,
      );
    }
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        if (sortOrder != null && sortOrder.isNotEmpty) 'sortOrder': sortOrder,
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.reactionTypesEndpoint,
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
              ?.map((r) => ReactionType.fromJson(r as Map<String, dynamic>))
              .toList() ??
          const [];

      _onServingCached?.call(false);
      return PaginatedList<ReactionType>(
        items: items,
        total: (data['total'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getReactionTypesFromDb(
          page: page,
          pageSize: pageSize,
          search: search,
        );
      }
      throw AppException.fromDio(e);
    }
  }

  Future<Catalogs> _getCatalogsFromDb() async {
    final db = _db!;
    final vaccineRows = await db.select(db.cachedVaccines).get();
    final reactionRows = await db.select(db.cachedReactionTypes).get();
    final vaccines = vaccineRows
        .map(
          (r) =>
              Vaccine.fromJson(jsonDecode(r.rawJson) as Map<String, dynamic>),
        )
        .toList();
    final reactions = reactionRows
        .map(
          (r) => ReactionType.fromJson(
            jsonDecode(r.rawJson) as Map<String, dynamic>,
          ),
        )
        .toList();
    return Catalogs(vaccines: vaccines, reactionTypes: reactions);
  }

  Future<PaginatedList<Vaccine>> _getVaccinesFromDb({
    required int page,
    required int pageSize,
    String? search,
  }) async {
    final rows = await _db!.select(_db.cachedVaccines).get();
    var items = rows
        .map(
          (r) =>
              Vaccine.fromJson(jsonDecode(r.rawJson) as Map<String, dynamic>),
        )
        .toList();
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      items = items
          .where(
            (v) =>
                v.name.toLowerCase().contains(q) ||
                (v.description?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }
    final start = (page - 1) * pageSize;
    final paged = start >= items.length
        ? <Vaccine>[]
        : items.skip(start).take(pageSize).toList();
    return PaginatedList<Vaccine>(
      items: paged,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: (items.length / pageSize).ceil().clamp(1, 9999),
    );
  }

  Future<PaginatedList<ReactionType>> _getReactionTypesFromDb({
    required int page,
    required int pageSize,
    String? search,
  }) async {
    final rows = await _db!.select(_db.cachedReactionTypes).get();
    var items = rows
        .map(
          (r) => ReactionType.fromJson(
            jsonDecode(r.rawJson) as Map<String, dynamic>,
          ),
        )
        .toList();
    if (search != null && search.trim().isNotEmpty) {
      final q = search.trim().toLowerCase();
      items = items
          .where(
            (r) =>
                r.name.toLowerCase().contains(q) ||
                (r.description?.toLowerCase().contains(q) ?? false),
          )
          .toList();
    }
    final start = (page - 1) * pageSize;
    final paged = start >= items.length
        ? <ReactionType>[]
        : items.skip(start).take(pageSize).toList();
    return PaginatedList<ReactionType>(
      items: paged,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: (items.length / pageSize).ceil().clamp(1, 9999),
    );
  }
}

/// Simulated mock implementation of [CatalogsRepository] for offline demo mode.
class MockCatalogsRepository extends CatalogsRepository {
  MockCatalogsRepository() : super();

  static final defaultVaccines = [
    const Vaccine(
      id: 'vac_hb0',
      name: 'Hepatitis B (HB-0)',
      description: 'Diberikan dalam 24 jam pertama setelah lahir',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_hb0_1',
          vaccineId: 'vac_hb0',
          doseNumber: 1,
          recommendedAgeMonths: 0,
          active: true,
        ),
      ],
    ),
    const Vaccine(
      id: 'vac_bcg',
      name: 'BCG',
      description: 'Mencegah tuberkulosis berat',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_bcg_1',
          vaccineId: 'vac_bcg',
          doseNumber: 1,
          recommendedAgeMonths: 1,
          active: true,
        ),
      ],
    ),
    const Vaccine(
      id: 'vac_polio',
      name: 'Polio (bOPV)',
      description: 'Oral Poliovirus Vaccine',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_polio_1',
          vaccineId: 'vac_polio',
          doseNumber: 1,
          recommendedAgeMonths: 1,
          active: true,
        ),
        VaccineDoseSchedule(
          id: 'vds_polio_2',
          vaccineId: 'vac_polio',
          doseNumber: 2,
          recommendedAgeMonths: 2,
          minIntervalDays: 28,
          active: true,
        ),
        VaccineDoseSchedule(
          id: 'vds_polio_3',
          vaccineId: 'vac_polio',
          doseNumber: 3,
          recommendedAgeMonths: 3,
          minIntervalDays: 28,
          active: true,
        ),
        VaccineDoseSchedule(
          id: 'vds_polio_4',
          vaccineId: 'vac_polio',
          doseNumber: 4,
          recommendedAgeMonths: 4,
          minIntervalDays: 28,
          active: true,
        ),
      ],
    ),
    const Vaccine(
      id: 'vac_dpt',
      name: 'DPT-HB-Hib',
      description: 'Difteri, Pertusis, Tetanus, Hepatitis B, Hib',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_dpt_1',
          vaccineId: 'vac_dpt',
          doseNumber: 1,
          recommendedAgeMonths: 2,
          active: true,
        ),
        VaccineDoseSchedule(
          id: 'vds_dpt_2',
          vaccineId: 'vac_dpt',
          doseNumber: 2,
          recommendedAgeMonths: 3,
          minIntervalDays: 28,
          active: true,
        ),
        VaccineDoseSchedule(
          id: 'vds_dpt_3',
          vaccineId: 'vac_dpt',
          doseNumber: 3,
          recommendedAgeMonths: 4,
          minIntervalDays: 28,
          active: true,
        ),
      ],
    ),
    const Vaccine(
      id: 'vac_mr',
      name: 'MR',
      description: 'Measles Rubella',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_mr_1',
          vaccineId: 'vac_mr',
          doseNumber: 1,
          recommendedAgeMonths: 9,
          active: true,
        ),
      ],
    ),
  ];

  static final defaultReactionTypes = [
    const ReactionType(
      id: 'rx_fever_mild',
      name: 'Demam Ringan (< 38.5°C)',
      description: 'Peningkatan suhu tubuh ringan pasca imunisasi',
      active: true,
    ),
    const ReactionType(
      id: 'rx_fever_high',
      name: 'Demam Tinggi (≥ 38.5°C)',
      description: 'Peningkatan suhu tubuh tinggi pasca imunisasi',
      active: true,
    ),
    const ReactionType(
      id: 'rx_pain_swelling',
      name: 'Bengkak / Nyeri Lokal',
      description: 'Kemerahan, nyeri atau pembengkakan di area suntikan',
      active: true,
    ),
    const ReactionType(
      id: 'rx_fussiness',
      name: 'Gelisah / Rewel',
      description: 'Anak rewel terus menerus lebih dari 3 jam',
      active: true,
    ),
  ];

  @override
  Future<Catalogs> getCatalogs() async {
    return Catalogs(
      vaccines: defaultVaccines,
      reactionTypes: defaultReactionTypes,
    );
  }

  @override
  Future<PaginatedList<Vaccine>> getVaccines({
    int page = 1,
    int pageSize = 50,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    var items = defaultVaccines;
    if (search != null && search.isNotEmpty) {
      final query = search.toLowerCase();
      items = items
          .where(
            (v) =>
                v.name.toLowerCase().contains(query) ||
                (v.description?.toLowerCase().contains(query) ?? false),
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

  @override
  Future<PaginatedList<ReactionType>> getReactionTypes({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    var items = defaultReactionTypes;
    if (search != null && search.isNotEmpty) {
      final query = search.toLowerCase();
      items = items
          .where(
            (r) =>
                r.name.toLowerCase().contains(query) ||
                (r.description?.toLowerCase().contains(query) ?? false),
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

/// Provider for [CatalogsRepository].
final catalogsRepositoryProvider = Provider<CatalogsRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockCatalogsRepository();
  }
  return CatalogsRepository(
    apiClient: ref.watch(apiClientProvider),
    db: ref.watch(appDatabaseProvider),
    isEffectivelyOnline: () =>
        ref.read(connectivityProvider).isEffectivelyOnline,
    onServingCached: (serving) =>
        ref.read(servingCachedDataProvider.notifier).setServingCached(serving),
  );
});
