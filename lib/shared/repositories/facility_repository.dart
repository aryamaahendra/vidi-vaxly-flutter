import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/catalogs.dart';
import '../models/facility.dart';
import '../models/user.dart';

/// Repository for querying health facilities.
class FacilityRepository {
  FacilityRepository({this.apiClient});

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

  /// Fetches facilities assigned to current worker via `GET /api/v1/facilities/my`.
  Future<List<Facility>> getMyFacilities() async {
    try {
      final response = await _client.dio.get<List<dynamic>>(
        '/api/v1/facilities/my',
      );
      final data = response.data;
      if (data == null) return const [];

      return data
          .map((f) => Facility.fromJson(f as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioException(e);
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
        '/api/v1/facilities',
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

      return PaginatedList<Facility>(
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
        'Facility not found',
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
  return FacilityRepository(apiClient: ref.watch(apiClientProvider));
});
