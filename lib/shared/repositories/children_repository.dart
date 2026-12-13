import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_executor.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/sync/offline_read_helper.dart';
import '../models/child_list_item.dart';
import '../models/child_detail.dart';
import '../models/child_guardian.dart';
import '../models/child_registration_result.dart';
import '../models/clinical_triage.dart';
import '../models/create_child_request.dart';
import '../models/immunization_status.dart';
import '../models/paginated_children.dart';
import '../models/update_child_request.dart';
import 'mocks/mock_children_repository.dart';
export 'mocks/mock_children_repository.dart';

/// Repository handling Child registry, KMS card SVGs, and Triage lookup.
class ChildrenRepository {
  ChildrenRepository({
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

  /// Lists paginated children with optional search and filters.
  ///
  /// Calls `GET /api/v1/children`.
  Future<PaginatedChildren> getChildren({
    int page = 1,
    int pageSize = 15,
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    String? guardianProfileId,
    ChildOverallStatus? immunizationStatus,
  }) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getChildrenFromDb(
        page: page,
        pageSize: pageSize,
        search: search,
        sex: sex,
      );
    }
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (sex != null) 'sex': sex.toWire(),
        if (facilityId != null && facilityId.trim().isNotEmpty)
          'facilityId': facilityId.trim(),
        if (wilayahId != null && wilayahId.trim().isNotEmpty)
          'wilayahId': wilayahId.trim(),
        if (guardianProfileId != null && guardianProfileId.trim().isNotEmpty)
          'guardianProfileId': guardianProfileId.trim(),
        if (immunizationStatus != null)
          'immunizationStatus': immunizationStatus.toWire(),
      };

      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childrenEndpoint,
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
      return PaginatedChildren.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getChildrenFromDb(
          page: page,
          pageSize: pageSize,
          search: search,
          sex: sex,
        );
      }
      throw AppException.fromDio(e);
    }
  }

  Future<PaginatedChildren> _getChildrenFromDb({
    required int page,
    required int pageSize,
    String? search,
    ChildSex? sex,
  }) async {
    final rows = await _db!.select(_db.cachedChildren).get();
    final query = search?.trim().toLowerCase() ?? '';
    final filtered = rows
        .where((r) {
          if (query.isEmpty) return true;
          return r.fullName.toLowerCase().contains(query) ||
              (r.nik?.toLowerCase().contains(query) ?? false) ||
              (r.medicalRecordId?.toLowerCase().contains(query) ?? false);
        })
        .map(
          (r) => ChildListItem.fromJson(
            jsonDecode(r.rawJson) as Map<String, dynamic>,
          ),
        )
        .where((c) => sex == null || c.sex == sex)
        .toList();

    final start = ((page - 1) * pageSize).clamp(0, filtered.length);
    final end = (start + pageSize).clamp(0, filtered.length);
    final totalPages = filtered.isEmpty
        ? 1
        : (filtered.length / pageSize).ceil();
    return PaginatedChildren(
      items: filtered.sublist(start, end),
      total: filtered.length,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
    );
  }

  /// Registers a new child with inline or linked guardian details.
  ///
  /// Calls `POST /api/v1/children`.
  /// Returns [ChildRegistrationSuccess] on 201.
  /// On 409 conflict, surfaces [ChildRegistrationGuardianConflict] or
  /// [ChildRegistrationDuplicateNikConflict] if details contain the IDs,
  /// otherwise throws [AppException].
  Future<ChildRegistrationResult> createChild(
    CreateChildRequest request,
  ) async {
    try {
      final response = await _client.dio.post<Map<String, dynamic>>(
        AppConfig.childrenEndpoint,
        data: request.toJson(),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      final child = ChildDetail.fromJson(data);
      return ChildRegistrationSuccess(child);
    } on DioException catch (e) {
      final exception = AppException.fromDio(e);
      if (exception.code == AppErrorCode.conflict ||
          exception.statusCode == 409) {
        final guardianProfileId = exception.conflictingGuardianProfileId;
        if (guardianProfileId != null && guardianProfileId.isNotEmpty) {
          return ChildRegistrationGuardianConflict(
            guardianProfileId: guardianProfileId,
            message: exception.message,
          );
        }

        final medicalRecordId = exception.conflictingMedicalRecordId;
        if (medicalRecordId != null && medicalRecordId.isNotEmpty) {
          return ChildRegistrationDuplicateNikConflict(
            medicalRecordId: medicalRecordId,
            message: exception.message,
          );
        }
      }
      throw exception;
    }
  }

  /// Retrieves full child details by ID.
  ///
  /// Calls `GET /api/v1/children/{id}`.
  Future<ChildDetail> getChild(String id) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getChildFromDb(id);
    }
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childDetailEndpoint(id),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      _onServingCached?.call(false);
      return ChildDetail.fromJson(data);
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getChildFromDb(id);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  Future<ChildDetail> _getChildFromDb(String id) async {
    final row =
        await (_db!.select(_db.cachedChildren)..where(
              (t) =>
                  t.localId.equals(id) |
                  t.serverId.equals(id) |
                  t.clientId.equals(id),
            ))
            .getSingleOrNull();
    if (row == null) {
      throw const AppException(
        'Child not found in offline cache',
        code: AppErrorCode.notFound,
      );
    }
    return ChildDetail.fromJson(
      jsonDecode(row.rawJson) as Map<String, dynamic>,
    );
  }

  /// Updates child demographic and domicile details.
  ///
  /// Calls `PATCH /api/v1/children/{id}`.
  Future<ChildDetail> updateChild(String id, UpdateChildRequest request) async {
    try {
      final response = await _client.dio.patch<Map<String, dynamic>>(
        AppConfig.childDetailEndpoint(id),
        data: request.toJson(),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      return ChildDetail.fromJson(data);
    } on DioException catch (e) {
      final parsed = AppException.fromDio(
        e,
        notFoundMessage: 'Child not found',
      );
      if (parsed.code == AppErrorCode.forbidden ||
          parsed.statusCode == 403 ||
          parsed.rawCode == 'FORBIDDEN') {
        throw const AppException(
          "You can only edit children registered in your facility's Wilayah or who have visited your facility. Record a visit first or ask an Admin.",
          code: AppErrorCode.forbidden,
          statusCode: 403,
          rawCode: 'FORBIDDEN',
        );
      }
      throw parsed;
    }
  }

  /// Fetches the Code 128 barcode SVG string for the child's KMS card.
  ///
  /// Calls `GET /api/v1/children/{id}/card/barcode` using [ResponseType.plain].
  /// Translates error responses cleanly to [AppException].
  Future<String> getCardBarcodeSvg(String id) async {
    try {
      final response = await _client.dio.get<String>(
        AppConfig.childBarcodeEndpoint(id),
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'image/svg+xml'},
        ),
      );

      final data = response.data;
      if (data == null || data.trim().isEmpty) {
        throw const AppException(
          'Empty barcode SVG response from server',
          code: AppErrorCode.internalError,
        );
      }

      return data;
    } on DioException catch (e) {
      throw _parseSvgDioException(e, notFoundMessage: 'Child not found');
    }
  }

  /// Fetches the QR code SVG string for the child's KMS card.
  ///
  /// Calls `GET /api/v1/children/{id}/card/qrcode` using [ResponseType.plain].
  /// Translates error responses cleanly to [AppException].
  Future<String> getCardQrCodeSvg(String id) async {
    try {
      final response = await _client.dio.get<String>(
        AppConfig.childQrcodeEndpoint(id),
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'image/svg+xml'},
        ),
      );

      final data = response.data;
      if (data == null || data.trim().isEmpty) {
        throw const AppException(
          'Empty QR code SVG response from server',
          code: AppErrorCode.internalError,
        );
      }

      return data;
    } on DioException catch (e) {
      throw _parseSvgDioException(e, notFoundMessage: 'Child not found');
    }
  }

  /// Looks up enriched clinical triage summary by scanned Medical Record ID.
  ///
  /// Calls `GET /api/v1/children/lookup/{medicalRecordId}`.
  /// Returns null when child is not found (404), allowing clean UI handling.
  Future<ClinicalTriage?> lookupTriage(String medicalRecordId) async {
    final normalizedId = medicalRecordId.trim().toUpperCase();
    if (normalizedId.isEmpty) {
      return null;
    }

    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _lookupTriageFromDb(normalizedId);
    }

    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childLookupEndpoint(normalizedId),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      _onServingCached?.call(false);
      return ClinicalTriage.fromJson(data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _lookupTriageFromDb(normalizedId);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  Future<ClinicalTriage?> _lookupTriageFromDb(String normalizedId) async {
    final row = await (_db!.select(
      _db.cachedChildren,
    )..where((t) => t.medicalRecordId.equals(normalizedId))).getSingleOrNull();
    if (row == null) return null;
    final raw = jsonDecode(row.rawJson) as Map<String, dynamic>;
    final detail = ChildDetail.fromJson(raw);
    return ClinicalTriage(
      id: detail.id,
      name: detail.name,
      sex: detail.sex,
      dateOfBirth: detail.dateOfBirth,
      medicalRecordId: detail.medicalRecordId,
      active: detail.active,
      wilayah: detail.wilayah,
      immunizationStatus: TriageImmunizationStatus(
        childId: detail.id,
        childOverallStatus: ChildOverallStatus.upToDate,
        dosesCompleted: 0,
      ),
    );
  }

  /// Helper to decode plain-text error responses from SVG endpoints into [AppException].
  AppException _parseSvgDioException(
    DioException e, {
    String? notFoundMessage,
  }) {
    final response = e.response;
    if (response != null && response.data is String) {
      try {
        final decoded = jsonDecode(response.data as String);
        if (decoded is Map<String, dynamic>) {
          return AppException.fromApiV1Error(
            decoded,
            statusCode: response.statusCode,
          );
        }
      } catch (_) {
        // Data wasn't JSON, fall through
      }
    }
    return AppException.fromDio(e, notFoundMessage: notFoundMessage);
  }
}

/// Simulated mock implementation of [ChildrenRepository] for offline demo mode (`USE_MOCK_AUTH=true`).
final childrenRepositoryProvider = Provider<ChildrenRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockChildrenRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return ChildrenRepository(
    apiClient: apiClient,
    db: db,
    isEffectivelyOnline: () =>
        ref.read(connectivityProvider).isEffectivelyOnline,
    onServingCached: (v) =>
        ref.read(servingCachedDataProvider.notifier).setServingCached(v),
  );
});
