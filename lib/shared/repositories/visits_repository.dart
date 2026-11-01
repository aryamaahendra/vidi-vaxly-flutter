import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/create_visit_request.dart';
import '../models/growth_measurement.dart';
import '../models/immunization_record.dart';
import '../models/kipi_report.dart';
import '../models/update_visit_request.dart';
import '../models/visit.dart';

/// Repository for clinical visit encounters, idempotency retry, draft lifecycle,
/// and growth measurement retrieval.
class VisitsRepository {
  VisitsRepository({this.apiClient});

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

  /// Submits an atomic clinical visit encounter via `POST /api/v1/visits`.
  ///
  /// Sends [idempotencyKey] in the `Idempotency-Key` HTTP header.
  /// Treats both `201 Created` and `200 OK` (idempotent replay) as successful.
  Future<Visit> createVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitsEndpoint,
        data: request.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// Lists clinical visit encounters for a child via `GET /api/v1/visits?childId=...`.
  Future<List<Visit>> getVisits({required String childId}) async {
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitsEndpoint,
        queryParameters: {'childId': childId},
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is List<dynamic>) {
        return parsed
            .map((e) => Visit.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  /// Loads a single visit encounter by ID via `GET /api/v1/visits/{id}`.
  Future<Visit> getVisit(String id) async {
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitDetailEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Updates an UNCOMMITTED draft visit encounter via `PATCH /api/v1/visits/{id}`.
  Future<Visit> updateVisit(String id, UpdateVisitRequest request) async {
    try {
      final response = await _client.dio.patch<dynamic>(
        AppConfig.visitDetailEndpoint(id),
        data: request.toJson(),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Finalizes an UNCOMMITTED draft visit into COMMITTED via `POST /api/v1/visits/{id}/commit`.
  Future<Visit> commitVisit(String id) async {
    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitCommitEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }
}

/// Simulated mock implementation of [VisitsRepository] for offline / mock auth mode.
class MockVisitsRepository extends VisitsRepository {
  MockVisitsRepository() : super();

  final List<Visit> _visits = [];
  final Map<String, Visit> _idempotentKeyStore = {};

  List<Visit> get debugVisits => List.unmodifiable(_visits);

  @override
  Future<Visit> createVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));

    // Check idempotency store for simulated replay (200 OK equivalent)
    if (_idempotentKeyStore.containsKey(idempotencyKey)) {
      return _idempotentKeyStore[idempotencyKey]!;
    }

    final now = DateTime.now();
    final visitId = 'vis_mock_${now.millisecondsSinceEpoch}';
    final isCommitted = request.commit;

    final immunizations = request.immunizations.asMap().entries.map((entry) {
      final index = entry.key;
      final input = entry.value;
      return ImmunizationRecord(
        id: 'ir_mock_${now.millisecondsSinceEpoch}_$index',
        visitId: visitId,
        vaccineId: input.vaccineId,
        vaccineDoseScheduleId: input.vaccineDoseScheduleId,
        doseNumber: input.doseNumber,
        lotBatch: input.lotBatch,
        vaccineNameSnapshot: 'Vaccine ${input.vaccineId}',
        createdAt: now,
        updatedAt: now,
        vaccine: ImmunizationVaccine(
          id: input.vaccineId,
          name: 'Vaccine ${input.vaccineId}',
        ),
      );
    }).toList();

    final GrowthMeasurement? growth = request.growthMeasurement != null
        ? GrowthMeasurement(
            id: 'gm_mock_${now.millisecondsSinceEpoch}',
            visitId: visitId,
            weightKg: request.growthMeasurement!.weightKg,
            heightCm: request.growthMeasurement!.heightCm,
            headCircumferenceCm: request.growthMeasurement!.headCircumferenceCm,
            createdAt: now,
            updatedAt: now,
          )
        : null;

    final kipiReports = request.kipiReports.asMap().entries.map((entry) {
      final index = entry.key;
      final input = entry.value;
      return KipiReport(
        id: 'kipi_mock_${now.millisecondsSinceEpoch}_$index',
        visitId: visitId,
        immunizationRecordId: input.immunizationRecordId,
        reactionTypeId: input.reactionTypeId,
        reactionTypeNameSnapshot: 'Reaction ${input.reactionTypeId}',
        notes: input.notes,
        createdAt: now,
        updatedAt: now,
        reactionType: KipiReactionType(
          id: input.reactionTypeId,
          name: 'Reaction ${input.reactionTypeId}',
        ),
        immunizationRecord: KipiImmunizationRecordSummary(
          id: input.immunizationRecordId,
          vaccineNameSnapshot: 'Linked Vaccine',
          doseNumber: 1,
        ),
      );
    }).toList();

    final visit = Visit(
      id: visitId,
      childId: request.childId,
      facilityId: request.facilityId,
      recordedById: 'usr_mock_1',
      status: isCommitted ? VisitStatus.committed : VisitStatus.uncommitted,
      committedAt: isCommitted ? now : null,
      committedById: isCommitted ? 'usr_mock_1' : null,
      committedBy: isCommitted
          ? const VisitUser(id: 'usr_mock_1', name: 'Bidan Nurlina')
          : null,
      active: true,
      visitDate: request.visitDate,
      recordedAt: now,
      temperature: request.temperature,
      isDateEstimated: request.isDateEstimated,
      idempotencyKey: idempotencyKey,
      createdAt: now,
      updatedAt: now,
      facility: VisitFacility(
        id: request.facilityId,
        name: 'Facility ${request.facilityId}',
      ),
      recordedBy: const VisitUser(id: 'usr_mock_1', name: 'Bidan Nurlina'),
      immunizations: immunizations,
      growthMeasurement: growth,
      kipiReports: kipiReports,
    );

    _visits.add(visit);
    _idempotentKeyStore[idempotencyKey] = visit;
    return visit;
  }

  @override
  Future<List<Visit>> getVisits({required String childId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    return _visits.where((v) => v.childId == childId && v.active).toList()
      ..sort((a, b) => b.visitDate.compareTo(a.visitDate));
  }

  @override
  Future<Visit> getVisit(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final visit = _visits.where((v) => v.id == id && v.active).firstOrNull;
    if (visit == null) {
      throw const AppException('Visit not found', code: AppErrorCode.notFound);
    }
    return visit;
  }

  @override
  Future<Visit> updateVisit(String id, UpdateVisitRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final index = _visits.indexWhere((v) => v.id == id && v.active);
    if (index == -1) {
      throw const AppException('Visit not found', code: AppErrorCode.notFound);
    }

    final current = _visits[index];
    if (current.status == VisitStatus.committed) {
      throw const AppException(
        'Visit is already committed and cannot be modified',
        code: AppErrorCode.validationError,
      );
    }

    final now = DateTime.now();

    // Handle temperature
    final double? updatedTemperature;
    if (request.clearTemperature) {
      updatedTemperature = null;
    } else if (request.temperature != null) {
      updatedTemperature = request.temperature;
    } else {
      updatedTemperature = current.temperature;
    }

    // Handle growth measurement
    final GrowthMeasurement? updatedGrowth;
    if (request.clearGrowthMeasurement) {
      updatedGrowth = null;
    } else if (request.growthMeasurement != null) {
      updatedGrowth = GrowthMeasurement(
        id:
            current.growthMeasurement?.id ??
            'gm_mock_${now.millisecondsSinceEpoch}',
        visitId: current.id,
        weightKg: request.growthMeasurement!.weightKg,
        heightCm: request.growthMeasurement!.heightCm,
        headCircumferenceCm: request.growthMeasurement!.headCircumferenceCm,
        createdAt: current.growthMeasurement?.createdAt ?? now,
        updatedAt: now,
      );
    } else {
      updatedGrowth = current.growthMeasurement;
    }

    // Handle immunizations
    final List<ImmunizationRecord> updatedImmunizations;
    if (request.immunizations != null) {
      updatedImmunizations = request.immunizations!.asMap().entries.map((
        entry,
      ) {
        final idx = entry.key;
        final input = entry.value;
        return ImmunizationRecord(
          id: 'ir_mock_${now.millisecondsSinceEpoch}_$idx',
          visitId: current.id,
          vaccineId: input.vaccineId,
          vaccineDoseScheduleId: input.vaccineDoseScheduleId,
          doseNumber: input.doseNumber,
          lotBatch: input.lotBatch,
          vaccineNameSnapshot: 'Vaccine ${input.vaccineId}',
          createdAt: now,
          updatedAt: now,
          vaccine: ImmunizationVaccine(
            id: input.vaccineId,
            name: 'Vaccine ${input.vaccineId}',
          ),
        );
      }).toList();
    } else {
      updatedImmunizations = current.immunizations;
    }

    // Handle KIPI reports
    final List<KipiReport> updatedKipi;
    if (request.kipiReports != null) {
      updatedKipi = request.kipiReports!.asMap().entries.map((entry) {
        final idx = entry.key;
        final input = entry.value;
        return KipiReport(
          id: 'kipi_mock_${now.millisecondsSinceEpoch}_$idx',
          visitId: current.id,
          immunizationRecordId: input.immunizationRecordId,
          reactionTypeId: input.reactionTypeId,
          reactionTypeNameSnapshot: 'Reaction ${input.reactionTypeId}',
          notes: input.notes,
          createdAt: now,
          updatedAt: now,
          reactionType: KipiReactionType(
            id: input.reactionTypeId,
            name: 'Reaction ${input.reactionTypeId}',
          ),
          immunizationRecord: KipiImmunizationRecordSummary(
            id: input.immunizationRecordId,
            vaccineNameSnapshot: 'Linked Vaccine',
            doseNumber: 1,
          ),
        );
      }).toList();
    } else {
      updatedKipi = current.kipiReports;
    }

    final updated = Visit(
      id: current.id,
      childId: current.childId,
      facilityId: current.facilityId,
      recordedById: current.recordedById,
      status: current.status,
      committedAt: current.committedAt,
      committedById: current.committedById,
      committedBy: current.committedBy,
      active: current.active,
      visitDate: request.visitDate ?? current.visitDate,
      recordedAt: current.recordedAt,
      temperature: updatedTemperature,
      isDateEstimated: current.isDateEstimated,
      idempotencyKey: current.idempotencyKey,
      createdAt: current.createdAt,
      updatedAt: now,
      facility: current.facility,
      recordedBy: current.recordedBy,
      immunizations: updatedImmunizations,
      growthMeasurement: updatedGrowth,
      kipiReports: updatedKipi,
    );

    _visits[index] = updated;
    return updated;
  }

  @override
  Future<Visit> commitVisit(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final index = _visits.indexWhere((v) => v.id == id && v.active);
    if (index == -1) {
      throw const AppException('Visit not found', code: AppErrorCode.notFound);
    }

    final current = _visits[index];
    if (current.status == VisitStatus.committed) {
      throw const AppException(
        'Visit is already committed',
        code: AppErrorCode.validationError,
      );
    }

    final now = DateTime.now();
    final committed = Visit(
      id: current.id,
      childId: current.childId,
      facilityId: current.facilityId,
      recordedById: current.recordedById,
      status: VisitStatus.committed,
      committedAt: now,
      committedById: 'usr_mock_1',
      committedBy: const VisitUser(id: 'usr_mock_1', name: 'Bidan Nurlina'),
      active: current.active,
      visitDate: current.visitDate,
      recordedAt: current.recordedAt,
      temperature: current.temperature,
      isDateEstimated: current.isDateEstimated,
      idempotencyKey: current.idempotencyKey,
      createdAt: current.createdAt,
      updatedAt: now,
      facility: current.facility,
      recordedBy: current.recordedBy,
      immunizations: current.immunizations,
      growthMeasurement: current.growthMeasurement,
      kipiReports: current.kipiReports,
    );

    _visits[index] = committed;
    return committed;
  }
}

/// Provides [VisitsRepository], switching to [MockVisitsRepository]
/// when [AppConfig.useMockAuth] is true.
final visitsRepositoryProvider = Provider<VisitsRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockVisitsRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return VisitsRepository(apiClient: apiClient);
});
