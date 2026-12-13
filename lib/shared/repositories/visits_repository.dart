import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_executor.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/sync/offline_read_helper.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/utils/uuid_utils.dart';
import '../models/create_visit_request.dart';
import '../models/growth_measurement.dart';
import '../models/immunization_record.dart';
import '../models/kipi_report.dart';
import '../models/update_visit_request.dart';
import '../models/visit.dart';
import 'mocks/mock_visits_repository.dart';
export 'mocks/mock_visits_repository.dart';

/// Repository for clinical visit encounters, idempotency retry, draft lifecycle,
/// and growth measurement retrieval.
class VisitsRepository {
  VisitsRepository({
    this.apiClient,
    AppDatabase? db,
    bool Function()? isEffectivelyOnline,
    void Function(bool)? onServingCached,
    String Function()? currentUserId,
    void Function()? onOutboxEnqueued,
  }) : _db = db,
       _isEffectivelyOnline = isEffectivelyOnline,
       _onServingCached = onServingCached,
       _currentUserId = currentUserId,
       _onOutboxEnqueued = onOutboxEnqueued;

  final ApiClient? apiClient;
  final AppDatabase? _db;
  final bool Function()? _isEffectivelyOnline;
  final void Function(bool)? _onServingCached;
  final String Function()? _currentUserId;
  final void Function()? _onOutboxEnqueued;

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

  /// Submits an atomic clinical visit encounter via `POST /api/v1/visits`,
  /// or persists locally and enqueues `create_visit` when offline or when the
  /// target child has pending Sync Outbox items.
  Future<Visit> createVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    final db = _db;
    if (db != null) {
      final hasPendingChild = await _hasPendingOutboxForChild(request.childId);
      final isProvisional = await _isProvisionalChild(request.childId);
      if (!_online || hasPendingChild || isProvisional) {
        return _enqueueCreateVisit(request, idempotencyKey: idempotencyKey);
      }
    }

    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitsEndpoint,
        data: request.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        await _upsertVisitToDb(visit);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (_isPreSendConnectionError(e) && db != null) {
        return _enqueueCreateVisit(request, idempotencyKey: idempotencyKey);
      }
      if (_isReceiveTimeoutError(e)) {
        throw const AppException(
          'Request timed out waiting for server response. You can retry or save to the Sync Outbox.',
          code: AppErrorCode.networkError,
        );
      }
      throw AppException.fromDio(e);
    }
  }

  /// Explicitly saves a create-visit operation to the Sync Outbox (e.g. after
  /// Staff chooses "Save to Outbox" on a mid-flight receive timeout).
  Future<Visit> saveCreateVisitToOutbox(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) {
    return _enqueueCreateVisit(request, idempotencyKey: idempotencyKey);
  }

  /// Lists clinical visit encounters for a child via `GET /api/v1/visits?childId=...`.
  Future<List<Visit>> getVisits({required String childId}) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getVisitsFromDb(childId);
    }
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitsEndpoint,
        queryParameters: {'childId': childId},
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is List<dynamic>) {
        _onServingCached?.call(false);
        return parsed
            .map((e) => Visit.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getVisitsFromDb(childId);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  Future<List<Visit>> _getVisitsFromDb(String childId) async {
    final rows =
        await (_db!.select(_db.cachedVisits)..where(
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

  /// Loads a single visit encounter by ID via `GET /api/v1/visits/{id}`.
  Future<Visit> getVisit(String id) async {
    if (!_online && _db != null) {
      _onServingCached?.call(true);
      return _getVisitFromDb(id);
    }
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitDetailEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        _onServingCached?.call(false);
        return Visit.fromJson(parsed);
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && _db != null) {
        _onServingCached?.call(true);
        return _getVisitFromDb(id);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  Future<Visit> _getVisitFromDb(String id) async {
    final row =
        await (_db!.select(_db.cachedVisits)..where(
              (t) =>
                  t.localId.equals(id) |
                  t.serverId.equals(id) |
                  t.clientId.equals(id),
            ))
            .getSingleOrNull();
    if (row == null) {
      throw const AppException(
        'Visit not found in offline cache',
        code: AppErrorCode.notFound,
      );
    }
    return Visit.fromJson(jsonDecode(row.rawJson) as Map<String, dynamic>);
  }

  /// Updates an UNCOMMITTED draft visit encounter via `PATCH /api/v1/visits/{id}`,
  /// or persists locally and enqueues `update_visit` when offline or when the
  /// target child/visit has pending Sync Outbox items.
  Future<Visit> updateVisit(String id, UpdateVisitRequest request) async {
    final db = _db;
    if (db != null) {
      final existing = await _findCachedVisitRow(id);
      final hasPending = await _hasPendingOutboxForVisit(
        id,
        childId: existing?.childServerId ?? existing?.childClientId,
      );
      final isLocalOnly = existing != null && existing.serverId == null;
      if (!_online || hasPending || isLocalOnly) {
        return _enqueueUpdateVisit(id, request, existing: existing);
      }
    }

    try {
      final response = await _client.dio.patch<dynamic>(
        AppConfig.visitDetailEndpoint(id),
        data: request.toJson(),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        await _upsertVisitToDb(visit);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (_isPreSendConnectionError(e) && db != null) {
        final existing = await _findCachedVisitRow(id);
        return _enqueueUpdateVisit(id, request, existing: existing);
      }
      if (_isReceiveTimeoutError(e)) {
        throw const AppException(
          'Request timed out waiting for server response. You can retry or save to the Sync Outbox.',
          code: AppErrorCode.networkError,
        );
      }
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Explicitly saves an update-visit operation to the Sync Outbox.
  Future<Visit> saveUpdateVisitToOutbox(
    String id,
    UpdateVisitRequest request,
  ) async {
    final existing = await _findCachedVisitRow(id);
    return _enqueueUpdateVisit(id, request, existing: existing);
  }

  /// Finalizes an UNCOMMITTED draft visit into COMMITTED via `POST /api/v1/visits/{id}/commit`,
  /// or persists locally and enqueues `commit_visit` when offline or when the
  /// target child/visit has pending Sync Outbox items.
  Future<Visit> commitVisit(String id) async {
    final db = _db;
    if (db != null) {
      final existing = await _findCachedVisitRow(id);
      final hasPending = await _hasPendingOutboxForVisit(
        id,
        childId: existing?.childServerId ?? existing?.childClientId,
      );
      final isLocalOnly = existing != null && existing.serverId == null;
      if (!_online || hasPending || isLocalOnly) {
        return _enqueueCommitVisit(id, existing: existing);
      }
    }

    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitCommitEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        await _upsertVisitToDb(visit);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (_isPreSendConnectionError(e) && db != null) {
        final existing = await _findCachedVisitRow(id);
        return _enqueueCommitVisit(id, existing: existing);
      }
      if (_isReceiveTimeoutError(e)) {
        throw const AppException(
          'Request timed out waiting for server response. You can retry or save to the Sync Outbox.',
          code: AppErrorCode.networkError,
        );
      }
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Explicitly saves a commit-visit operation to the Sync Outbox.
  Future<Visit> saveCommitVisitToOutbox(String id) async {
    final existing = await _findCachedVisitRow(id);
    return _enqueueCommitVisit(id, existing: existing);
  }

  bool _isPreSendConnectionError(DioException e) {
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout;
  }

  bool _isReceiveTimeoutError(DioException e) {
    return e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout;
  }

  Future<bool> _hasPendingOutboxForChild(String childId) async {
    final db = _db;
    if (db == null) return false;
    final rows =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  (t.targetClientId.equals(childId) |
                      t.targetServerId.equals(childId)) &
                  t.status.isIn(const [
                    'pending',
                    'in_flight',
                    'conflict',
                    'rejected',
                  ]),
            ))
            .get();
    return rows.isNotEmpty;
  }

  Future<bool> _isProvisionalChild(String childId) async {
    final db = _db;
    if (db == null) return false;
    final row =
        await (db.select(db.cachedChildren)..where(
              (t) =>
                  t.localId.equals(childId) |
                  t.serverId.equals(childId) |
                  t.clientId.equals(childId),
            ))
            .getSingleOrNull();
    return row != null && row.serverId == null;
  }

  Future<bool> _hasPendingOutboxForVisit(
    String visitId, {
    String? childId,
  }) async {
    final db = _db;
    if (db == null) return false;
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
                    'pending',
                    'in_flight',
                    'conflict',
                    'rejected',
                  ]),
            ))
            .get();
    return rows.isNotEmpty;
  }

  Future<CachedVisit?> _findCachedVisitRow(String id) async {
    final db = _db;
    if (db == null) return null;
    return (db.select(db.cachedVisits)..where(
          (t) =>
              t.localId.equals(id) |
              t.serverId.equals(id) |
              t.clientId.equals(id),
        ))
        .getSingleOrNull();
  }

  Future<void> _upsertVisitToDb(Visit visit) async {
    final db = _db;
    if (db == null) return;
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

  Future<Visit> _enqueueCreateVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    final db = _db;
    if (db == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }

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
      if (childServerId != null) 'childId': childServerId,
      if (childClientId != null) 'childClientId': childClientId,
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

    final visit = Visit(
      id: visitClientId,
      clientId: visitClientId,
      childId: childServerId ?? childClientId ?? request.childId,
      facilityId: request.facilityId,
      recordedById: _currentUserId?.call() ?? '',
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
      recordedBy: VisitUser(id: _currentUserId?.call() ?? '', name: ''),
      version: 1,
      immunizations: immInputs
          .map(
            (e) => ImmunizationRecord.fromJson({
              'id': e.clientId!,
              'visitId': visitClientId,
              'childId': childServerId ?? childClientId ?? request.childId,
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
              userId: _currentUserId?.call() ?? '',
              type: 'create_visit',
              targetClientId: Value(visitClientId),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    _onOutboxEnqueued?.call();
    return visit;
  }

  Future<Visit> _enqueueUpdateVisit(
    String id,
    UpdateVisitRequest request, {
    CachedVisit? existing,
  }) async {
    final db = _db;
    if (db == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }

    final baseVersion = existing?.version ?? 1;
    final isLocalOnly = existing == null || existing.serverId == null;
    final targetClientId = isLocalOnly ? (existing?.clientId ?? id) : null;
    final targetServerId = existing?.serverId;
    final operationId = UuidUtils.v4();

    final currentVisit = existing != null
        ? Visit.fromJson(jsonDecode(existing.rawJson) as Map<String, dynamic>)
        : Visit(
            id: id,
            childId: '',
            facilityId: '',
            recordedById: _currentUserId?.call() ?? '',
            status: VisitStatus.uncommitted,
            active: true,
            visitDate: request.visitDate ?? DateTime.now().toUtc(),
            recordedAt: DateTime.now().toUtc(),
            createdAt: DateTime.now().toUtc(),
            updatedAt: DateTime.now().toUtc(),
            facility: const VisitFacility(id: '', name: ''),
            recordedBy: VisitUser(id: _currentUserId?.call() ?? '', name: ''),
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
      updatedAt: DateTime.now().toUtc(),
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
      if (targetClientId != null) 'visitClientId': targetClientId,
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
              userId: _currentUserId?.call() ?? '',
              type: 'update_visit',
              targetClientId: Value(targetClientId),
              targetServerId: Value(targetServerId),
              baseVersion: Value(baseVersion),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    _onOutboxEnqueued?.call();
    return updatedVisit;
  }

  Future<Visit> _enqueueCommitVisit(String id, {CachedVisit? existing}) async {
    final db = _db;
    if (db == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }

    final baseVersion = existing?.version ?? 1;
    final isLocalOnly = existing == null || existing.serverId == null;
    final targetClientId = isLocalOnly ? (existing?.clientId ?? id) : null;
    final targetServerId = existing?.serverId;
    final operationId = UuidUtils.v4();
    final now = DateTime.now().toUtc();

    final currentVisit = existing != null
        ? Visit.fromJson(jsonDecode(existing.rawJson) as Map<String, dynamic>)
        : Visit(
            id: id,
            childId: '',
            facilityId: '',
            recordedById: _currentUserId?.call() ?? '',
            status: VisitStatus.committed,
            active: true,
            visitDate: now,
            recordedAt: now,
            createdAt: now,
            updatedAt: now,
            committedAt: now,
            facility: const VisitFacility(id: '', name: ''),
            recordedBy: VisitUser(id: _currentUserId?.call() ?? '', name: ''),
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
      committedById: _currentUserId?.call(),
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

    final payload = <String, dynamic>{
      if (targetClientId != null) 'visitClientId': targetClientId,
    };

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
              userId: _currentUserId?.call() ?? '',
              type: 'commit_visit',
              targetClientId: Value(targetClientId),
              targetServerId: Value(targetServerId),
              baseVersion: Value(baseVersion),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    _onOutboxEnqueued?.call();
    return committedVisit;
  }
}

/// Simulated mock implementation of [VisitsRepository] for offline / mock auth mode.
final visitsRepositoryProvider = Provider<VisitsRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockVisitsRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return VisitsRepository(
    apiClient: apiClient,
    db: ref.watch(appDatabaseProvider),
    isEffectivelyOnline: () =>
        ref.read(connectivityProvider).isEffectivelyOnline,
    onServingCached: (v) =>
        ref.read(servingCachedDataProvider.notifier).setServingCached(v),
    currentUserId: () {
      final session = ref.read(sessionProvider);
      return session is SessionAuthenticated ? session.user.id : '';
    },
    onOutboxEnqueued: () =>
        ref.read(syncEngineProvider.notifier).refreshCounts(),
  );
});
