import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/child_detail.dart';
import '../models/child_guardian.dart';
import '../models/child_list_item.dart';
import '../models/child_registration_result.dart';
import '../models/clinical_triage.dart';
import '../models/create_child_request.dart';
import '../models/immunization_status.dart';
import '../models/paginated_children.dart';
import '../models/update_child_request.dart';

/// Repository handling Child registry, KMS card SVGs, and Triage lookup.
class ChildrenRepository {
  ChildrenRepository({this.apiClient});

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

      return PaginatedChildren.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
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

      return ChildDetail.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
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

      return ClinicalTriage.fromJson(data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return null;
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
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
class MockChildrenRepository extends ChildrenRepository {
  MockChildrenRepository() : super();

  final List<ChildDetail> _children = [
    ChildDetail(
      id: 'ch_mock_1',
      name: 'Muhammad Rizky',
      nik: '3201010101230001',
      dateOfBirth: DateTime(2023, 6, 15),
      sex: ChildSex.male,
      bloodType: ChildBloodType.o,
      medicalRecordId: 'IMN-2024-00042',
      active: true,
      wilayah: const ChildWilayahSummary(
        id: 'wil_kabobona',
        name: 'Kabobona',
        code: '72.01.01.2001',
        level: 'DESA_KELURAHAN',
      ),
      placeOfBirth: 'Bogor',
      guardians: const [
        ChildGuardian(
          id: 'cg_mock_1',
          name: 'Siti Rahma',
          relationshipType: ChildRelationshipType.mother,
          nik: '3201015505900001',
          phone: '+6281234567890',
          address: 'Jl. Melati No. 12',
        ),
      ],
      createdAt: DateTime(2024, 1, 1),
      updatedAt: DateTime(2024, 1, 1),
    ),
    ChildDetail(
      id: 'ch_mock_2',
      name: 'Aisyah Putri',
      nik: '3201010202230002',
      dateOfBirth: DateTime(2023, 9, 20),
      sex: ChildSex.female,
      bloodType: ChildBloodType.a,
      medicalRecordId: 'IMN-2024-00043',
      active: true,
      wilayah: const ChildWilayahSummary(
        id: 'wil_kabobona',
        name: 'Kabobona',
        code: '72.01.01.2001',
        level: 'DESA_KELURAHAN',
      ),
      placeOfBirth: 'Bogor',
      guardians: const [
        ChildGuardian(
          id: 'cg_mock_2',
          name: 'Ahmad Fauzi',
          relationshipType: ChildRelationshipType.father,
          nik: '3201011005880002',
          phone: '+6281298765432',
          address: 'Jl. Kenanga No. 5',
        ),
      ],
      createdAt: DateTime(2024, 1, 15),
      updatedAt: DateTime(2024, 1, 15),
    ),
  ];

  @override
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
    var filtered = _children.where((c) => c.active).toList();

    if (search != null && search.trim().isNotEmpty) {
      final query = search.trim().toLowerCase();
      filtered = filtered
          .where(
            (c) =>
                c.name.toLowerCase().contains(query) ||
                c.medicalRecordId.toLowerCase().contains(query),
          )
          .toList();
    }

    if (sex != null) {
      filtered = filtered.where((c) => c.sex == sex).toList();
    }

    if (wilayahId != null && wilayahId.trim().isNotEmpty) {
      filtered = filtered.where((c) => c.wilayah.id == wilayahId).toList();
    }

    final total = filtered.length;
    final totalPages = (total / pageSize).ceil().clamp(1, 99999);
    final startIndex = (page - 1) * pageSize;
    final pagedItems = startIndex < total
        ? filtered.skip(startIndex).take(pageSize).toList()
        : <ChildDetail>[];

    final items = pagedItems
        .map(
          (c) => ChildListItem(
            id: c.id,
            name: c.name,
            medicalRecordId: c.medicalRecordId,
            dateOfBirth: c.dateOfBirth,
            sex: c.sex,
            wilayah: c.wilayah,
            guardians: c.guardians,
            immunizationStatus: const ChildRosterImmunizationStatus(
              childId: 'ch_mock',
              childOverallStatus: 'up_to_date',
              seriesCompletion: SeriesCompletion(
                isComplete: false,
                totalSeries: 5,
                completedSeries: 4,
              ),
            ),
            latestGrowthMeasurement: const ChildGrowthMeasurement(
              weightKg: 8.5,
              heightCm: 71.0,
            ),
          ),
        )
        .toList();

    return PaginatedChildren(
      items: items,
      total: total,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
    );
  }

  @override
  Future<ChildRegistrationResult> createChild(
    CreateChildRequest request,
  ) async {
    // Check duplicate child NIK
    if (request.nik != null && request.nik!.isNotEmpty) {
      final existingChild = _children.cast<ChildDetail?>().firstWhere(
        (c) => c?.nik == request.nik,
        orElse: () => null,
      );
      if (existingChild != null) {
        return ChildRegistrationDuplicateNikConflict(
          medicalRecordId: existingChild.medicalRecordId,
          message: 'Child with this NIK already registered',
        );
      }
    }

    // Check duplicate guardian NIK
    if (request.guardian.guardianProfileId == null &&
        request.guardian.nik != null &&
        request.guardian.nik!.isNotEmpty) {
      for (final child in _children) {
        for (final g in child.guardians) {
          if (g.nik == request.guardian.nik) {
            return ChildRegistrationGuardianConflict(
              guardianProfileId: 'gp_${g.id}',
              message: 'Guardian with this NIK already registered',
            );
          }
        }
      }
    }

    final newId = 'ch_mock_${_children.length + 1}';
    final generatedMrecId = 'IMN-2024-000${40 + _children.length + 1}';
    final guardianId =
        request.guardian.guardianProfileId ?? 'cg_mock_${_children.length + 1}';

    final createdChild = ChildDetail(
      id: newId,
      name: request.name,
      nik: request.nik,
      dateOfBirth: request.dateOfBirth,
      sex: request.sex,
      bloodType: request.bloodType,
      medicalRecordId: generatedMrecId,
      active: true,
      wilayah: ChildWilayahSummary(
        id: request.wilayahId,
        name: 'Desa Kabobona',
        level: 'DESA_KELURAHAN',
      ),
      placeOfBirth: request.placeOfBirth,
      disability: request.disability,
      contraindicationNotes: request.contraindicationNotes,
      guardians: [
        ChildGuardian(
          id: guardianId,
          name: request.guardian.name ?? 'Guardian',
          relationshipType: request.guardian.relationshipType,
          nik: request.guardian.nik,
          phone: request.guardian.phone,
          address: request.guardian.address,
        ),
      ],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _children.insert(0, createdChild);
    return ChildRegistrationSuccess(createdChild);
  }

  @override
  Future<ChildDetail> getChild(String id) async {
    final child = _children.cast<ChildDetail?>().firstWhere(
      (c) => c?.id == id,
      orElse: () => null,
    );
    if (child == null) {
      throw const AppException(
        'Child not found',
        code: AppErrorCode.notFound,
        statusCode: 404,
      );
    }
    return child;
  }

  @override
  Future<ChildDetail> updateChild(String id, UpdateChildRequest request) async {
    final index = _children.indexWhere((c) => c.id == id);
    if (index == -1) {
      throw const AppException(
        'Child not found',
        code: AppErrorCode.notFound,
        statusCode: 404,
      );
    }

    // Check duplicate child NIK
    if (request.nik != null && request.nik!.isNotEmpty) {
      final conflictingChild = _children.cast<ChildDetail?>().firstWhere(
        (c) => c?.id != id && c?.nik == request.nik,
        orElse: () => null,
      );
      if (conflictingChild != null) {
        throw AppException(
          'Child with this NIK already registered',
          code: AppErrorCode.conflict,
          statusCode: 409,
          details: {'medicalRecordId': conflictingChild.medicalRecordId},
        );
      }
    }

    final current = _children[index];
    final updated = ChildDetail(
      id: current.id,
      name: request.name ?? current.name,
      nik: request.nik ?? current.nik,
      placeOfBirth: request.placeOfBirth ?? current.placeOfBirth,
      dateOfBirth: request.dateOfBirth ?? current.dateOfBirth,
      sex: request.sex ?? current.sex,
      bloodType: request.bloodType ?? current.bloodType,
      medicalRecordId: current.medicalRecordId,
      disability: request.disability ?? current.disability,
      contraindicationNotes:
          request.contraindicationNotes ?? current.contraindicationNotes,
      active: current.active,
      wilayah: request.wilayahId != null
          ? ChildWilayahSummary(
              id: request.wilayahId!,
              name: 'Updated Wilayah',
              level: 'DESA_KELURAHAN',
            )
          : current.wilayah,
      guardians: current.guardians,
      createdAt: current.createdAt,
      updatedAt: DateTime.now(),
    );

    _children[index] = updated;
    return updated;
  }

  @override
  Future<String> getCardBarcodeSvg(String id) async {
    final child = await getChild(id);
    return '<svg xmlns="http://www.w3.org/2000/svg" width="300" height="100">'
        '<rect width="300" height="100" fill="#ffffff"/>'
        '<text x="20" y="50" font-family="monospace" font-size="16">${child.medicalRecordId}</text>'
        '</svg>';
  }

  @override
  Future<String> getCardQrCodeSvg(String id) async {
    final child = await getChild(id);
    return '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200">'
        '<rect width="200" height="200" fill="#ffffff"/>'
        '<text x="20" y="100" font-family="monospace" font-size="14">${child.medicalRecordId}</text>'
        '</svg>';
  }

  @override
  Future<ClinicalTriage?> lookupTriage(String medicalRecordId) async {
    final normalized = medicalRecordId.trim().toUpperCase();
    final child = _children.cast<ChildDetail?>().firstWhere(
      (c) => c?.medicalRecordId.toUpperCase() == normalized,
      orElse: () => null,
    );

    if (child == null) {
      return null;
    }

    return ClinicalTriage(
      id: child.id,
      name: child.name,
      sex: child.sex,
      dateOfBirth: child.dateOfBirth,
      medicalRecordId: child.medicalRecordId,
      active: child.active,
      wilayah: child.wilayah,
      bloodType: child.bloodType,
      disability: child.disability,
      contraindications: child.contraindicationNotes,
      guardians: child.guardians
          .map(
            (g) => TriageGuardian(
              id: g.id,
              name: g.name,
              relationship: g.relationshipType.toWire(),
              phone: g.phone,
            ),
          )
          .toList(),
      immunizationStatus: TriageImmunizationStatus(
        childId: child.id,
        childOverallStatus: ChildOverallStatus.upToDate,
        dosesCompleted: 3,
        vaccines: const [],
        overdueDoses: const [],
        nextDueDoses: const [],
        dosesDueToday: const [],
        seriesCompletion: const SeriesCompletion(
          isComplete: false,
          totalSeries: 5,
          completedSeries: 3,
        ),
      ),
      latestGrowthMeasurement: TriageGrowthMeasurement(
        weightKg: 8.5,
        heightCm: 71.0,
        visitDate: DateTime(2024, 2, 1),
      ),
      recentVisits: [
        TriageRecentVisit(
          id: 'vis_mock_1',
          visitDate: DateTime(2024, 2, 1),
          facilityName: 'Posyandu Melati',
          administeredVaccines: const ['Polio 1', 'BCG'],
        ),
      ],
    );
  }
}

/// Provides [ChildrenRepository], switching to [MockChildrenRepository]
/// when [AppConfig.useMockAuth] is true.
final childrenRepositoryProvider = Provider<ChildrenRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockChildrenRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return ChildrenRepository(apiClient: apiClient);
});
