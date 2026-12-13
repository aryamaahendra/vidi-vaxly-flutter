import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/visits/data/models/create_visit_request.dart';
import 'package:my_app/features/visits/data/models/growth_measurement.dart';
import 'package:my_app/features/visits/data/models/immunization_record.dart';
import 'package:my_app/features/visits/data/models/kipi_report.dart';
import 'package:my_app/features/visits/data/models/update_visit_request.dart';
import 'package:my_app/features/visits/data/models/visit.dart';
import 'package:my_app/features/visits/data/repositories/visits_repository.dart';

/// Test fake for [VisitsRepository] providing controllable in-memory data
/// and recording calls for verification.
class FakeVisitsRepository implements VisitsRepository {
  FakeVisitsRepository({List<Visit>? initialVisits}) {
    if (initialVisits != null) {
      _visits.addAll(initialVisits);
      for (final v in initialVisits) {
        if (v.idempotencyKey != null) {
          _idempotentStore[v.idempotencyKey!] = v;
        }
      }
    }
  }

  @override
  get apiClient => null;

  final List<Visit> _visits = [];
  final Map<String, Visit> _idempotentStore = {};

  // Inspection tracking
  final List<String> capturedIdempotencyKeys = [];
  final List<CreateVisitRequest> capturedCreateRequests = [];
  final List<String> capturedCommitIds = [];
  final List<Map<String, dynamic>> capturedUpdateCalls = [];

  // Configurable errors/behavior
  AppException? nextCreateError;
  AppException? nextGetVisitsError;
  AppException? nextGetVisitError;
  AppException? nextUpdateError;
  AppException? nextCommitError;

  int createCallCount = 0;

  List<Visit> get visits => List.unmodifiable(_visits);

  @override
  Future<Visit> createVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    createCallCount++;
    capturedIdempotencyKeys.add(idempotencyKey);
    capturedCreateRequests.add(request);

    if (nextCreateError != null) {
      final err = nextCreateError!;
      nextCreateError = null;
      throw err;
    }

    // Idempotent replay: if key already exists, return stored visit (200 OK equivalent)
    if (_idempotentStore.containsKey(idempotencyKey)) {
      return _idempotentStore[idempotencyKey]!;
    }

    final now = DateTime.now();
    final visitId = 'vis_fake_${_visits.length + 1}';
    final isCommitted = request.commit;

    final immunizations = request.immunizations.asMap().entries.map((entry) {
      final idx = entry.key;
      final input = entry.value;
      return ImmunizationRecord(
        id: 'ir_fake_${visitId}_$idx',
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
            id: 'gm_fake_$visitId',
            visitId: visitId,
            weightKg: request.growthMeasurement!.weightKg,
            heightCm: request.growthMeasurement!.heightCm,
            headCircumferenceCm: request.growthMeasurement!.headCircumferenceCm,
            createdAt: now,
            updatedAt: now,
          )
        : null;

    final kipiReports = request.kipiReports.asMap().entries.map((entry) {
      final idx = entry.key;
      final input = entry.value;
      return KipiReport(
        id: 'kipi_fake_${visitId}_$idx',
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
      recordedById: 'usr_fake_1',
      status: isCommitted ? VisitStatus.committed : VisitStatus.uncommitted,
      committedAt: isCommitted ? now : null,
      committedById: isCommitted ? 'usr_fake_1' : null,
      committedBy: isCommitted
          ? const VisitUser(id: 'usr_fake_1', name: 'Bidan Nurlina')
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
      recordedBy: const VisitUser(id: 'usr_fake_1', name: 'Bidan Nurlina'),
      immunizations: immunizations,
      growthMeasurement: growth,
      kipiReports: kipiReports,
    );

    _visits.add(visit);
    _idempotentStore[idempotencyKey] = visit;
    return visit;
  }

  @override
  Future<List<Visit>> getVisits({required String childId}) async {
    if (nextGetVisitsError != null) {
      final err = nextGetVisitsError!;
      nextGetVisitsError = null;
      throw err;
    }

    return _visits.where((v) => v.childId == childId && v.active).toList()
      ..sort((a, b) => b.visitDate.compareTo(a.visitDate));
  }

  @override
  Future<Visit> getVisit(String id) async {
    if (nextGetVisitError != null) {
      final err = nextGetVisitError!;
      nextGetVisitError = null;
      throw err;
    }

    final visit = _visits.where((v) => v.id == id && v.active).firstOrNull;
    if (visit == null) {
      throw const AppException('Visit not found', code: AppErrorCode.notFound);
    }
    return visit;
  }

  @override
  Future<Visit> updateVisit(String id, UpdateVisitRequest request) async {
    capturedUpdateCalls.add({'id': id, 'request': request});

    if (nextUpdateError != null) {
      final err = nextUpdateError!;
      nextUpdateError = null;
      throw err;
    }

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

    final double? updatedTemperature;
    if (request.clearTemperature) {
      updatedTemperature = null;
    } else if (request.temperature != null) {
      updatedTemperature = request.temperature;
    } else {
      updatedTemperature = current.temperature;
    }

    final GrowthMeasurement? updatedGrowth;
    if (request.clearGrowthMeasurement) {
      updatedGrowth = null;
    } else if (request.growthMeasurement != null) {
      updatedGrowth = GrowthMeasurement(
        id: current.growthMeasurement?.id ?? 'gm_fake_$id',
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

    final List<ImmunizationRecord> updatedImmunizations;
    if (request.immunizations != null) {
      updatedImmunizations = request.immunizations!.asMap().entries.map((
        entry,
      ) {
        final idx = entry.key;
        final input = entry.value;
        return ImmunizationRecord(
          id: 'ir_fake_${id}_$idx',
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

    final List<KipiReport> updatedKipi;
    if (request.kipiReports != null) {
      updatedKipi = request.kipiReports!.asMap().entries.map((entry) {
        final idx = entry.key;
        final input = entry.value;
        return KipiReport(
          id: 'kipi_fake_${id}_$idx',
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
    capturedCommitIds.add(id);

    if (nextCommitError != null) {
      final err = nextCommitError!;
      nextCommitError = null;
      throw err;
    }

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
      committedById: 'usr_fake_1',
      committedBy: const VisitUser(id: 'usr_fake_1', name: 'Bidan Nurlina'),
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

  @override
  Future<Visit> saveCreateVisitToOutbox(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) => createVisit(request, idempotencyKey: idempotencyKey);

  @override
  Future<Visit> saveUpdateVisitToOutbox(
    String id,
    UpdateVisitRequest request,
  ) => updateVisit(id, request);

  @override
  Future<Visit> saveCommitVisitToOutbox(String id) => commitVisit(id);
}
