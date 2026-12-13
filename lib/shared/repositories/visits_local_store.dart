import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import '../../core/errors/app_exception.dart';
import '../../core/sync/offline_read_helper.dart';
import '../../core/sync/sync_constants.dart';
import '../../core/utils/uuid_utils.dart';
import '../models/create_visit_request.dart';
import '../models/growth_measurement.dart';
import '../models/immunization_record.dart';
import '../models/kipi_report.dart';
import '../models/update_visit_request.dart';
import '../models/visit.dart';

/// Local Drift persistence and Sync Outbox queueing collaborator for
/// [VisitsRepository].
class VisitsLocalStore {
  const VisitsLocalStore(this.db);

  final AppDatabase db;

  /// Lists cached visits belonging to [childId].
  Future<List<Visit>> getVisits(String childId) async {
    final rows =
        await (db.select(db.cachedVisits)..where(
              (t) =>
                  t.childServerId.equals(childId) |
                  t.childClientId.equals(childId),
            ))
            .get();
    return rows
        .map(
          (r) => Visit.fromJson(jsonDecode(r.rawJson) as Map<String, dynamic>),
        )
        .toList();
  }

  /// Loads a single cached [Visit] by local, server, or client ID.
  Future<Visit> getVisit(String id) async {
    final row = await findCachedVisitRow(id);
    if (row == null) {
      throw const AppException(
        'Visit not found in offline cache',
        code: AppErrorCode.notFound,
      );
    }
    return Visit.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
  }

  Future<CachedVisit?> findCachedVisitRow(String id) {
    return (db.select(db.cachedVisits)..where(
          (t) =>
              t.localId.equals(id) |
              t.serverId.equals(id) |
              t.clientId.equals(id),
        ))
        .getSingleOrNull();
  }

  Future<bool> hasPendingOutboxForChildOrProvisional(String childId) async {
    final childRow =
        await (db.select(db.cachedChildren)..where(
              (t) =>
                  t.localId.equals(childId) |
                  t.serverId.equals(childId) |
                  t.clientId.equals(childId),
            ))
            .getSingleOrNull();
    if (childRow != null && childRow.serverId == null) return true;
    return hasPendingOutboxForChild(db, childId);
  }

  Future<bool> hasPendingOutboxForVisit(
    String visitId, {
    String? childId,
  }) async {
    final rows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  (t.targetClientId.equals(visitId) |
                      t.targetServerId.equals(visitId) |
                      (childId != null
                          ? (t.targetClientId.equals(childId) |
                                t.targetServerId.equals(childId))
                          : const Constant(false))) &
                  t.status.isIn(const [
                    OutboxStatus.pending,
                    OutboxStatus.inFlight,
                    OutboxStatus.conflict,
                    OutboxStatus.rejected,
                  ]),
            ))
            .get();
    return rows.isNotEmpty;
  }

  Future<void> upsertVisit(Visit visit) async {
    await db
        .into(db.cachedVisits)
        .insertOnConflictUpdate(
          CachedVisitsCompanion.insert(
            localId: visit.id,
            serverId: Value(visit.id),
            clientId: Value(visit.clientId),
            childServerId: Value(visit.childId),
            facilityId: Value(visit.facilityId),
            visitDate: Value(visit.visitDate.toIso8601String()),
            status: Value(visit.status.toWire()),
            version: Value(visit.version),
            rawJson: jsonEncode(visit.toJson()),
          ),
        );
  }

  Future<Visit> enqueueCreateVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
    required String userId,
  }) async {
    final visitClientId = UuidUtils.v4();
    final operationId = UuidUtils.v4();
    final now = DateTime.now().toUtc();

    final isWalkIn =
        request.childId.isEmpty && request.childMedicalRecordId != null;
    final childRow = isWalkIn
        ? null
        : await (db.select(db.cachedChildren)..where(
                (t) =>
                    t.localId.equals(request.childId) |
                    t.serverId.equals(request.childId) |
                    t.clientId.equals(request.childId),
              ))
              .getSingleOrNull();

    final isProvisionalChild = childRow != null && childRow.serverId == null;
    final childServerId = isWalkIn
        ? null
        : (isProvisionalChild ? null : (childRow?.serverId ?? request.childId));
    final childClientId = isWalkIn
        ? null
        : (isProvisionalChild ? (childRow.clientId ?? request.childId) : null);

    // Assign clientIds to offline immunizations so KIPI reports can chain.
    final immInputs = request.immunizations.map((imm) {
      final cid = imm.clientId ?? UuidUtils.v4();
      return CreateImmunizationRecordInput(
        vaccineId: imm.vaccineId,
        doseNumber: imm.doseNumber,
        vaccineDoseScheduleId: imm.vaccineDoseScheduleId,
        lotBatch: imm.lotBatch,
        clientId: cid,
      );
    }).toList();

    final payload = <String, dynamic>{
      'childId': ?childServerId,
      'childClientId': ?childClientId,
      if (request.childMedicalRecordId != null)
        'childMedicalRecordId': request.childMedicalRecordId,
      'facilityId': request.facilityId,
      'visitDate': request.visitDate.toIso8601String(),
      if (request.temperature != null) 'temperature': request.temperature,
      'isDateEstimated': request.isDateEstimated,
      'commit': request.commit,
      'immunizations': immInputs.map((e) => e.toJson()).toList(),
      if (request.growthMeasurement != null)
        'growthMeasurement': request.growthMeasurement!.toJson(),
      'kipiReports': request.kipiReports.map((e) => e.toJson()).toList(),
    };

    final resolvedChildId = childServerId ?? childClientId ?? request.childId;
    final visit = Visit(
      id: visitClientId,
      clientId: visitClientId,
      childId: resolvedChildId,
      facilityId: request.facilityId,
      recordedById: userId,
      status: request.commit ? VisitStatus.committed : VisitStatus.uncommitted,
      active: true,
      visitDate: request.visitDate,
      recordedAt: now,
      createdAt: now,
      updatedAt: now,
      committedAt: request.commit ? now : null,
      temperature: request.temperature,
      isDateEstimated: request.isDateEstimated,
      idempotencyKey: idempotencyKey,
      facility: VisitFacility(id: request.facilityId, name: ''),
      recordedBy: VisitUser(id: userId, name: ''),
      version: 1,
      immunizations: immInputs
          .map(
            (e) => ImmunizationRecord.fromJson({
              'id': e.clientId!,
              'visitId': visitClientId,
              'childId': resolvedChildId,
              'vaccineId': e.vaccineId,
              'doseNumber': e.doseNumber,
              'administeredAt': request.visitDate.toIso8601String(),
              'createdAt': now.toIso8601String(),
              'updatedAt': now.toIso8601String(),
              'lotBatch': e.lotBatch,
              'vaccineDoseScheduleId': e.vaccineDoseScheduleId,
              'vaccine': {'id': e.vaccineId, 'name': ''},
              'vaccineNameSnapshot': '',
            }),
          )
          .toList(),
      growthMeasurement: request.growthMeasurement != null
          ? GrowthMeasurement.fromJson({
              'id': UuidUtils.v4(),
              'visitId': visitClientId,
              'measuredAt': request.visitDate.toIso8601String(),
              'createdAt': now.toIso8601String(),
              'updatedAt': now.toIso8601String(),
              'weightKg': request.growthMeasurement!.weightKg,
              'heightCm': request.growthMeasurement!.heightCm,
              'headCircumferenceCm':
                  request.growthMeasurement!.headCircumferenceCm,
            })
          : null,
      kipiReports: request.kipiReports
          .map(
            (k) => KipiReport(
              id: UuidUtils.v4(),
              visitId: visitClientId,
              reactionTypeId: k.reactionTypeId,
              reactionTypeNameSnapshot: '',
              immunizationRecordId: k.immunizationRecordId.isNotEmpty
                  ? k.immunizationRecordId
                  : (k.immunizationClientId ?? ''),
              createdAt: now,
              updatedAt: now,
              notes: k.notes,
              reactionType: KipiReactionType(id: k.reactionTypeId, name: ''),
              immunizationRecord: KipiImmunizationRecordSummary(
                id: k.immunizationRecordId.isNotEmpty
                    ? k.immunizationRecordId
                    : (k.immunizationClientId ?? ''),
                vaccineNameSnapshot: '',
                doseNumber: 1,
              ),
            ),
          )
          .toList(),
    );

    await db.transaction(() async {
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: visitClientId,
              clientId: Value(visitClientId),
              childServerId: Value(childServerId),
              childClientId: Value(childClientId),
              childMedicalRecordId: Value(request.childMedicalRecordId),
              facilityId: Value(request.facilityId),
              visitDate: Value(request.visitDate.toIso8601String()),
              status: Value(visit.status.toWire()),
              version: const Value(1),
              rawJson: jsonEncode(visit.toJson()),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: operationId,
              userId: userId,
              type: OutboxOpType.createVisit,
              targetClientId: Value(visitClientId),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    return visit;
  }

  Future<Visit> enqueueUpdateVisit(
    String id,
    UpdateVisitRequest request, {
    required String userId,
    CachedVisit? existing,
  }) async {
    final baseVersion = existing?.version ?? 1;
    final isLocalOnly = existing == null || existing.serverId == null;
    final targetClientId = isLocalOnly ? (existing?.clientId ?? id) : null;
    final targetServerId = existing?.serverId;
    final operationId = UuidUtils.v4();
    final now = DateTime.now().toUtc();

    final currentVisit = _decodeOrFallbackVisit(
      existing,
      id: id,
      userId: userId,
      visitDate: request.visitDate ?? now,
      status: VisitStatus.uncommitted,
      version: baseVersion,
    );

    final updatedVisit = Visit(
      id: currentVisit.id,
      clientId: currentVisit.clientId ?? targetClientId,
      childId: currentVisit.childId,
      facilityId: currentVisit.facilityId,
      recordedById: currentVisit.recordedById,
      status: currentVisit.status,
      active: currentVisit.active,
      visitDate: request.visitDate ?? currentVisit.visitDate,
      recordedAt: currentVisit.recordedAt,
      createdAt: currentVisit.createdAt,
      updatedAt: now,
      committedAt: currentVisit.committedAt,
      committedById: currentVisit.committedById,
      committedBy: currentVisit.committedBy,
      temperature: request.temperature ?? currentVisit.temperature,
      isDateEstimated: currentVisit.isDateEstimated,
      idempotencyKey: currentVisit.idempotencyKey,
      facility: currentVisit.facility,
      recordedBy: currentVisit.recordedBy,
      immunizations: currentVisit.immunizations,
      growthMeasurement: currentVisit.growthMeasurement,
      kipiReports: currentVisit.kipiReports,
      version: baseVersion,
    );

    final payload = <String, dynamic>{
      'visitClientId': ?targetClientId,
      ...request.toJson(),
    };

    await db.transaction(() async {
      if (existing != null) {
        await (db.update(
          db.cachedVisits,
        )..where((t) => t.localId.equals(existing.localId))).write(
          CachedVisitsCompanion(
            facilityId: Value(updatedVisit.facilityId),
            visitDate: Value(updatedVisit.visitDate.toIso8601String()),
            rawJson: Value(jsonEncode(updatedVisit.toJson())),
          ),
        );
      }
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: operationId,
              userId: userId,
              type: OutboxOpType.updateVisit,
              targetClientId: Value(targetClientId),
              targetServerId: Value(targetServerId),
              baseVersion: Value(baseVersion),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    return updatedVisit;
  }

  Future<Visit> enqueueCommitVisit(
    String id, {
    required String userId,
    CachedVisit? existing,
  }) async {
    final baseVersion = existing?.version ?? 1;
    final isLocalOnly = existing == null || existing.serverId == null;
    final targetClientId = isLocalOnly ? (existing?.clientId ?? id) : null;
    final targetServerId = existing?.serverId;
    final operationId = UuidUtils.v4();
    final now = DateTime.now().toUtc();

    final currentVisit = _decodeOrFallbackVisit(
      existing,
      id: id,
      userId: userId,
      visitDate: now,
      status: VisitStatus.committed,
      version: baseVersion,
    );

    final committedVisit = Visit(
      id: currentVisit.id,
      clientId: currentVisit.clientId ?? targetClientId,
      childId: currentVisit.childId,
      facilityId: currentVisit.facilityId,
      recordedById: currentVisit.recordedById,
      status: VisitStatus.committed,
      active: currentVisit.active,
      visitDate: currentVisit.visitDate,
      recordedAt: currentVisit.recordedAt,
      createdAt: currentVisit.createdAt,
      updatedAt: now,
      committedAt: now,
      committedById: userId,
      committedBy: currentVisit.committedBy,
      temperature: currentVisit.temperature,
      isDateEstimated: currentVisit.isDateEstimated,
      idempotencyKey: currentVisit.idempotencyKey,
      facility: currentVisit.facility,
      recordedBy: currentVisit.recordedBy,
      immunizations: currentVisit.immunizations,
      growthMeasurement: currentVisit.growthMeasurement,
      kipiReports: currentVisit.kipiReports,
      version: baseVersion,
    );

    final payload = <String, dynamic>{'visitClientId': ?targetClientId};

    await db.transaction(() async {
      if (existing != null) {
        await (db.update(
          db.cachedVisits,
        )..where((t) => t.localId.equals(existing.localId))).write(
          CachedVisitsCompanion(
            status: const Value('COMMITTED'),
            rawJson: Value(jsonEncode(committedVisit.toJson())),
          ),
        );
      }
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: operationId,
              userId: userId,
              type: OutboxOpType.commitVisit,
              targetClientId: Value(targetClientId),
              targetServerId: Value(targetServerId),
              baseVersion: Value(baseVersion),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    return committedVisit;
  }

  Visit _decodeOrFallbackVisit(
    CachedVisit? existing, {
    required String id,
    required String userId,
    required DateTime visitDate,
    required VisitStatus status,
    required int version,
  }) {
    if (existing != null) {
      return Visit.fromJson(
        jsonDecode(existing.rawJson) as Map<String, dynamic>,
      );
    }
    final now = DateTime.now().toUtc();
    return Visit(
      id: id,
      childId: '',
      facilityId: '',
      recordedById: userId,
      status: status,
      active: true,
      visitDate: visitDate,
      recordedAt: now,
      createdAt: now,
      updatedAt: now,
      committedAt: status == VisitStatus.committed ? now : null,
      facility: const VisitFacility(id: '', name: ''),
      recordedBy: VisitUser(id: userId, name: ''),
      version: version,
    );
  }
}
