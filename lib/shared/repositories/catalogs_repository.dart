import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/catalogs.dart';

/// Repository for fetching session-cached reference catalogs.
class CatalogsRepository {
  CatalogsRepository({this.apiClient});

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

  /// Fetches combined reference catalogs via `GET /api/v1/meta/catalogs`.
  Future<Catalogs> getCatalogs() async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/api/v1/meta/catalogs',
      );
      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }
      return Catalogs.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioException(e);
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
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        if (sortOrder != null && sortOrder.isNotEmpty) 'sortOrder': sortOrder,
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/api/v1/vaccines',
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

      return PaginatedList<Vaccine>(
        items: items,
        total: (data['total'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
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
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.isNotEmpty) 'search': search,
        if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        if (sortOrder != null && sortOrder.isNotEmpty) 'sortOrder': sortOrder,
      };
      final response = await _client.dio.get<Map<String, dynamic>>(
        '/api/v1/reaction-types',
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

      return PaginatedList<ReactionType>(
        items: items,
        total: (data['total'] as num?)?.toInt() ?? items.length,
        page: (data['page'] as num?)?.toInt() ?? page,
        pageSize: (data['pageSize'] as num?)?.toInt() ?? pageSize,
        totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
      );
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
        'Resource not found',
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
  return CatalogsRepository(apiClient: ref.watch(apiClientProvider));
});
