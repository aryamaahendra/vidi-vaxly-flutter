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

  /// Lists cached visits belonging to [childId], ordered by `visitDate` desc.
  Future<List<Visit>> getVisits(String childId) async {
    final childRow = await _findChildRow(childId);
    final ids = <String>{
      childId,
      if (childRow != null) childRow.localId,
      if (childRow?.serverId != null) childRow!.serverId!,
      if (childRow?.clientId != null) childRow!.clientId!,
    };
    final medicalRecordId = childRow?.medicalRecordId;

    final rows =
        await (db.select(db.cachedVisits)
              ..where(
                (t) =>
                    t.childServerId.isIn(ids) |
                    t.childClientId.isIn(ids) |
                    (medicalRecordId != null && medicalRecordId.isNotEmpty
                        ? t.childMedicalRecordId.equals(medicalRecordId)
                        : const Constant(false)),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.visitDate)]))
            .get();
    return rows
        .map(
          (r) => Visit.fromJson(jsonDecode(r.rawJson) as Map<String, dynamic>),
        )
        .toList();
  }

  /// Resolves a child's promoted `serverId` and provisional status from Drift.
  Future<({String? serverId, bool isProvisional})> resolveChildSyncState(
    String childId,
  ) async {
    final childRow = await _findChildRow(childId);
    if (childRow == null) {
      return (serverId: null, isProvisional: false);
    }
    return (
      serverId: childRow.serverId,
      isProvisional: childRow.isProvisional || childRow.serverId == null,
    );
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

  Future<CachedVisit?> findCachedVisitRow(String id) async {
    final rows =
        await (db.select(db.cachedVisits)..where(
              (t) =>
                  t.localId.equals(id) |
                  t.serverId.equals(id) |
                  t.clientId.equals(id),
            ))
            .get();
    if (rows.isEmpty) return null;
    return rows.firstWhere(
      (r) => r.serverId == id || r.localId == id,
      orElse: () => rows.first,
    );
  }

  Future<bool> hasPendingOutboxForChildOrProvisional(
    String childId, {
    String? childMedicalRecordId,
  }) async {
    CachedChildrenData? childRow;
    if (childId.isNotEmpty) {
      childRow = await _findChildRow(childId);
    } else if (childMedicalRecordId != null &&
        childMedicalRecordId.isNotEmpty) {
      final rows = await (db.select(
        db.cachedChildren,
      )..where((t) => t.medicalRecordId.equals(childMedicalRecordId))).get();
      if (rows.isNotEmpty) childRow = rows.first;
    }
    if (childRow != null) {
      if (childRow.isProvisional || childRow.serverId == null) return true;
      for (final candidate in <String>{
        childRow.localId,
        if (childRow.serverId != null) childRow.serverId!,
        if (childRow.clientId != null) childRow.clientId!,
      }) {
        if (await hasPendingOutboxForChild(db, candidate)) return true;
      }
      return false;
    }
    if (childId.isEmpty) return false;
    return hasPendingOutboxForChild(db, childId);
  }

  Future<bool> hasPendingOutboxForVisit(
    String visitId, {
    String? childId,
    String? clientId,
    String? serverId,
  }) async {
    final visitIds = <String>{visitId, ?clientId, ?serverId};
    final rows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  (t.targetClientId.isIn(visitIds) |
                      t.targetServerId.isIn(visitIds) |
                      (childId != null
                          ? (t.targetClientId.equals(childId) |
                                t.targetServerId.equals(childId))
                          : const Constant(false))) &
                  t.status.isIn(OutboxStatus.activeStatuses),
            ))
            .get();
    return rows.isNotEmpty;
  }

  Future<void> upsertVisit(Visit visit) async {
    await db.transaction(() async {
      final matches =
          await (db.select(db.cachedVisits)..where(
                (t) =>
                    t.serverId.equals(visit.id) |
                    t.localId.equals(visit.id) |
                    (visit.clientId != null
                        ? (t.clientId.equals(visit.clientId!) |
                              t.localId.equals(visit.clientId!))
                        : const Constant(false)),
              ))
              .get();

      CachedVisit? existing;
      if (matches.isNotEmpty) {
        existing = matches.firstWhere(
          (r) => r.serverId == visit.id,
          orElse: () => matches.first,
        );
        if (matches.length > 1) {
          final duplicateLocalIds = matches
              .where((r) => r.localId != existing!.localId)
              .map((r) => r.localId)
              .toList();
          if (duplicateLocalIds.isNotEmpty) {
            await (db.delete(
              db.cachedVisits,
            )..where((t) => t.localId.isIn(duplicateLocalIds))).go();
          }
        }
      }

      final resolvedLocalId = existing?.localId ?? visit.id;
      final resolvedClientId = existing?.clientId ?? visit.clientId;
      final visitToStore =
          resolvedClientId != null && visit.clientId != resolvedClientId
          ? Visit.fromJson({...visit.toJson(), 'clientId': resolvedClientId})
          : visit;

      await db
          .into(db.cachedVisits)
          .insertOnConflictUpdate(
            CachedVisitsCompanion.insert(
              localId: resolvedLocalId,
              serverId: Value(visit.id),
              clientId: Value(resolvedClientId),
              childServerId: Value(visit.childId),
              childClientId: Value(existing?.childClientId),
              childMedicalRecordId: Value(existing?.childMedicalRecordId),
              facilityId: Value(visit.facilityId),
              visitDate: Value(visit.visitDate.toIso8601String()),
              status: Value(visit.status.toWire()),
              version: Value(visit.version),
              rawJson: jsonEncode(visitToStore.toJson()),
            ),
          );
    });
  }

  Future<Visit> enqueueCreateVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
    required String userId,
  }) async {
    final visitClientId = UuidUtils.v4();
    // Reuse the direct-request idempotency key so sync/push deduplicates
    // against a visit that may have committed before a mid-flight timeout.
    final operationId = idempotencyKey;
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
    final targets = await _resolveVisitOutboxTargets(id, existing);
    final targetClientId = targets.targetClientId;
    final targetServerId = targets.targetServerId;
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

    final resolvedVisitDate = request.visitDate ?? currentVisit.visitDate;
    final resolvedTemperature = request.clearTemperature
        ? null
        : (request.temperature ?? currentVisit.temperature);

    final immInputs = request.immunizations
        ?.map(
          (imm) => CreateImmunizationRecordInput(
            vaccineId: imm.vaccineId,
            doseNumber: imm.doseNumber,
            vaccineDoseScheduleId: imm.vaccineDoseScheduleId,
            lotBatch: imm.lotBatch,
            clientId: imm.clientId ?? UuidUtils.v4(),
          ),
        )
        .toList();

    final resolvedImmunizations = immInputs != null
        ? immInputs
              .map(
                (e) => ImmunizationRecord.fromJson({
                  'id': e.clientId!,
                  'visitId': currentVisit.id,
                  'childId': currentVisit.childId,
                  'vaccineId': e.vaccineId,
                  'doseNumber': e.doseNumber,
                  'administeredAt': resolvedVisitDate.toIso8601String(),
                  'createdAt': now.toIso8601String(),
                  'updatedAt': now.toIso8601String(),
                  'lotBatch': e.lotBatch,
                  'vaccineDoseScheduleId': e.vaccineDoseScheduleId,
                  'vaccine': {'id': e.vaccineId, 'name': ''},
                  'vaccineNameSnapshot': '',
                }),
              )
              .toList()
        : currentVisit.immunizations;

    final resolvedGrowth = request.clearGrowthMeasurement
        ? null
        : (request.growthMeasurement != null
              ? GrowthMeasurement.fromJson({
                  'id': currentVisit.growthMeasurement?.id ?? UuidUtils.v4(),
                  'visitId': currentVisit.id,
                  'measuredAt': resolvedVisitDate.toIso8601String(),
                  'createdAt':
                      currentVisit.growthMeasurement?.createdAt
                          .toIso8601String() ??
                      now.toIso8601String(),
                  'updatedAt': now.toIso8601String(),
                  'weightKg': request.growthMeasurement!.weightKg,
                  'heightCm': request.growthMeasurement!.heightCm,
                  'headCircumferenceCm':
                      request.growthMeasurement!.headCircumferenceCm,
                })
              : currentVisit.growthMeasurement);

    final resolvedKipiReports = request.kipiReports != null
        ? request.kipiReports!
              .map(
                (k) => KipiReport(
                  id: UuidUtils.v4(),
                  visitId: currentVisit.id,
                  reactionTypeId: k.reactionTypeId,
                  reactionTypeNameSnapshot: '',
                  immunizationRecordId: k.immunizationRecordId.isNotEmpty
                      ? k.immunizationRecordId
                      : (k.immunizationClientId ?? ''),
                  createdAt: now,
                  updatedAt: now,
                  notes: k.notes,
                  reactionType: KipiReactionType(
                    id: k.reactionTypeId,
                    name: '',
                  ),
                  immunizationRecord: KipiImmunizationRecordSummary(
                    id: k.immunizationRecordId.isNotEmpty
                        ? k.immunizationRecordId
                        : (k.immunizationClientId ?? ''),
                    vaccineNameSnapshot: '',
                    doseNumber: 1,
                  ),
                ),
              )
              .toList()
        : currentVisit.kipiReports;

    final updatedVisit = Visit(
      id: currentVisit.id,
      clientId: currentVisit.clientId ?? targetClientId,
      childId: currentVisit.childId,
      facilityId: currentVisit.facilityId,
      recordedById: currentVisit.recordedById,
      status: currentVisit.status,
      active: currentVisit.active,
      visitDate: resolvedVisitDate,
      recordedAt: currentVisit.recordedAt,
      createdAt: currentVisit.createdAt,
      updatedAt: now,
      committedAt: currentVisit.committedAt,
      committedById: currentVisit.committedById,
      committedBy: currentVisit.committedBy,
      temperature: resolvedTemperature,
      isDateEstimated: currentVisit.isDateEstimated,
      idempotencyKey: currentVisit.idempotencyKey,
      facility: currentVisit.facility,
      recordedBy: currentVisit.recordedBy,
      immunizations: resolvedImmunizations,
      growthMeasurement: resolvedGrowth,
      kipiReports: resolvedKipiReports,
      version: baseVersion,
    );

    final payload = <String, dynamic>{
      'visitClientId': ?targetClientId,
      ...request.toJson(),
      if (immInputs != null)
        'immunizations': immInputs.map((e) => e.toJson()).toList(),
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
    final targets = await _resolveVisitOutboxTargets(id, existing);
    final targetClientId = targets.targetClientId;
    final targetServerId = targets.targetServerId;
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

  Future<({String? targetClientId, String? targetServerId})>
  _resolveVisitOutboxTargets(String id, CachedVisit? existing) async {
    if (existing != null) {
      final isLocalOnly = existing.serverId == null;
      return (
        targetClientId: isLocalOnly ? (existing.clientId ?? id) : null,
        targetServerId: existing.serverId,
      );
    }
    final queuedCreate =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  t.type.equals(OutboxOpType.createVisit) &
                  t.targetClientId.equals(id),
            ))
            .get();
    if (queuedCreate.isNotEmpty) {
      return (targetClientId: id, targetServerId: null);
    }
    return (targetClientId: null, targetServerId: id);
  }

  Future<CachedChildrenData?> _findChildRow(String childId) async {
    final rows =
        await (db.select(db.cachedChildren)..where(
              (t) =>
                  t.localId.equals(childId) |
                  t.serverId.equals(childId) |
                  t.clientId.equals(childId),
            ))
            .get();
    if (rows.isEmpty) return null;
    return rows.firstWhere(
      (r) => r.serverId == childId || r.localId == childId,
      orElse: () => rows.first,
    );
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
