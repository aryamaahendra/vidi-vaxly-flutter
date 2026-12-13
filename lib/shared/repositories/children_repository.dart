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
    this._currentUserId,
    this._onOutboxEnqueued,
  });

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
  /// Registers a new child and guardian(s).
  ///
  /// Calls `POST /api/v1/children` when online, or writes optimistically to
  /// Drift + Sync Outbox when offline or on pre-send connection error.
  Future<ChildRegistrationResult> createChild(
    CreateChildRequest request, {
    bool forceOutbox = false,
  }) async {
    if (!forceOutbox && _online) {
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
        await _upsertChildToDb(child);
        return ChildRegistrationSuccess(child);
      } on DioException catch (e) {
        if (e.type == DioExceptionType.receiveTimeout) {
          throw const AmbiguousWriteTimeoutException();
        }
        if (isPreSendConnectionError(e) && _db != null) {
          return _createChildOffline(request);
        }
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

    return _createChildOffline(request);
  }

  Future<ChildRegistrationResult> _createChildOffline(
    CreateChildRequest request,
  ) async {
    final db = _db;
    if (db == null) {
      throw const AppException(
        'Offline storage unavailable',
        code: AppErrorCode.networkError,
      );
    }

    final clientId = UuidUtils.v4();
    final operationId = UuidUtils.v4();
    final guardianClientId = UuidUtils.v4();

    final payload = Map<String, dynamic>.from(request.toJson());
    payload['clientId'] = clientId;
    payload['guardianClientId'] = guardianClientId;

    final child = ChildDetail(
      id: clientId,
      name: request.name,
      dateOfBirth: request.dateOfBirth,
      sex: request.sex,
      medicalRecordId: '',
      active: true,
      wilayah: ChildWilayahSummary(id: request.wilayahId, name: ''),
      nik: request.nik,
      placeOfBirth: request.placeOfBirth,
      bloodType: request.bloodType,
      disability: request.disability,
      contraindicationNotes: request.contraindicationNotes,
      version: 1,
      clientId: clientId,
      isProvisional: true,
    );

    final rawMap = <String, dynamic>{
      'id': clientId,
      'clientId': clientId,
      'name': child.name,
      'dateOfBirth': child.dateOfBirth.toIso8601String(),
      'sex': child.sex.toWire(),
      'medicalRecordId': '',
      'active': true,
      'wilayah': {'id': request.wilayahId, 'name': ''},
      if (child.nik != null) 'nik': child.nik,
      if (child.placeOfBirth != null) 'placeOfBirth': child.placeOfBirth,
      if (child.bloodType != null) 'bloodType': child.bloodType!.toWire(),
      if (child.disability != null) 'disability': child.disability,
      if (child.contraindicationNotes != null)
        'contraindicationNotes': child.contraindicationNotes,
      'version': 1,
      'isProvisional': true,
      'guardians': const <Map<String, dynamic>>[],
    };

    await db.transaction(() async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: clientId,
              clientId: Value(clientId),
              nik: Value(request.nik),
              fullName: request.name,
              wilayahId: Value(request.wilayahId),
              version: const Value(1),
              isProvisional: const Value(true),
              rawJson: jsonEncode(rawMap),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: operationId,
              userId: _currentUserId?.call() ?? '',
              type: 'create_child',
              targetClientId: Value(clientId),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    _onOutboxEnqueued?.call();
    return ChildRegistrationSuccess(child);
  }

  Future<void> _upsertChildToDb(ChildDetail child) async {
    final db = _db;
    if (db == null) return;
    final rawMap = <String, dynamic>{
      'id': child.id,
      'name': child.name,
      'dateOfBirth': child.dateOfBirth.toIso8601String(),
      'sex': child.sex.toWire(),
      'medicalRecordId': child.medicalRecordId,
      'active': child.active,
      'wilayah': {'id': child.wilayah.id, 'name': child.wilayah.name},
      if (child.nik != null) 'nik': child.nik,
      if (child.placeOfBirth != null) 'placeOfBirth': child.placeOfBirth,
      if (child.bloodType != null) 'bloodType': child.bloodType!.toWire(),
      if (child.disability != null) 'disability': child.disability,
      if (child.contraindicationNotes != null)
        'contraindicationNotes': child.contraindicationNotes,
      'version': child.version,
      'isProvisional': child.isProvisional,
      'guardians': child.guardians.map((g) => g.toJson()).toList(),
    };
    await db
        .into(db.cachedChildren)
        .insertOnConflictUpdate(
          CachedChildrenCompanion.insert(
            localId: child.id,
            serverId: Value(child.id),
            clientId: Value(child.clientId),
            medicalRecordId: Value(child.medicalRecordId),
            nik: Value(child.nik),
            fullName: child.name,
            wilayahId: Value(child.wilayah.id),
            version: Value(child.version),
            isProvisional: Value(child.isProvisional),
            rawJson: jsonEncode(rawMap),
          ),
        );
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
  /// Calls `PATCH /api/v1/children/{id}` when online with no pending outbox
  /// items, or writes optimistically to Drift + Sync Outbox.
  Future<ChildDetail> updateChild(
    String id,
    UpdateChildRequest request, {
    bool forceOutbox = false,
  }) async {
    final hasPending = await _hasPendingOutboxForChild(id);
    if (!forceOutbox && _online && !hasPending) {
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

        final child = ChildDetail.fromJson(data);
        await _upsertChildToDb(child);
        return child;
      } on DioException catch (e) {
        if (e.type == DioExceptionType.receiveTimeout) {
          throw const AmbiguousWriteTimeoutException();
        }
        if (isPreSendConnectionError(e) && _db != null) {
          return _updateChildOffline(id, request);
        }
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

    return _updateChildOffline(id, request);
  }

  Future<bool> _hasPendingOutboxForChild(String id) async {
    final db = _db;
    if (db == null) return false;
    final childRow =
        await (db.select(db.cachedChildren)..where(
              (t) =>
                  t.localId.equals(id) |
                  t.serverId.equals(id) |
                  t.clientId.equals(id),
            ))
            .getSingleOrNull();
    if (childRow?.isProvisional == true) return true;
    final pending =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  (t.targetClientId.equals(id) | t.targetServerId.equals(id)) &
                  (t.status.equals('pending') |
                      t.status.equals('in_flight') |
                      t.status.equals('conflict')),
            ))
            .get();
    return pending.isNotEmpty;
  }

  Future<ChildDetail> _updateChildOffline(
    String id,
    UpdateChildRequest request,
  ) async {
    final db = _db;
    if (db == null) {
      throw const AppException(
        'Offline storage unavailable',
        code: AppErrorCode.networkError,
      );
    }

    final existing =
        await (db.select(db.cachedChildren)..where(
              (t) =>
                  t.localId.equals(id) |
                  t.serverId.equals(id) |
                  t.clientId.equals(id),
            ))
            .getSingleOrNull();
    if (existing == null) {
      throw const AppException(
        'Child not found in offline cache',
        code: AppErrorCode.notFound,
      );
    }

    final rawMap = Map<String, dynamic>.from(
      jsonDecode(existing.rawJson) as Map<String, dynamic>,
    );
    final reqJson = request.toJson();
    rawMap.addAll(reqJson);
    if (request.wilayahId != null) {
      rawMap['wilayah'] = {'id': request.wilayahId, 'name': ''};
    }

    final operationId = UuidUtils.v4();
    await db.transaction(() async {
      await (db.update(
        db.cachedChildren,
      )..where((t) => t.localId.equals(existing.localId))).write(
        CachedChildrenCompanion(
          fullName: Value(request.name ?? existing.fullName),
          nik: Value(request.nik ?? existing.nik),
          wilayahId: Value(request.wilayahId ?? existing.wilayahId),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: operationId,
              userId: _currentUserId?.call() ?? '',
              type: 'update_child',
              targetClientId: Value(existing.clientId),
              targetServerId: Value(existing.serverId),
              baseVersion: Value(existing.version),
              payloadJson: jsonEncode(reqJson),
            ),
          );
    });

    _onOutboxEnqueued?.call();
    return ChildDetail.fromJson(rawMap);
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
      final triage = ClinicalTriage.fromJson(data);
      if (_db != null) {
        await _writeReadCache('triage:$normalizedId', data);
      }
      return triage;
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

    if (row == null) {
      final cachedTriage = await _readReadCache('triage:$normalizedId');
      if (cachedTriage != null) {
        try {
          return ClinicalTriage.fromJson(cachedTriage);
        } catch (_) {
          // Fall through if cached triage payload is malformed.
        }
      }
      return null;
    }

    final raw = jsonDecode(row.rawJson) as Map<String, dynamic>;
    final detail = ChildDetail.fromJson(raw);

    // Load local visits for this child to hydrate growth measurements and recent visits.
    final visitRows =
        await (_db.select(_db.cachedVisits)
              ..where(
                (t) =>
                    (row.serverId != null
                        ? t.childServerId.equals(row.serverId!)
                        : const Constant(false)) |
                    (row.clientId != null
                        ? t.childClientId.equals(row.clientId!)
                        : const Constant(false)) |
                    t.childServerId.equals(row.localId) |
                    t.childMedicalRecordId.equals(normalizedId),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.visitDate)]))
            .get();

    TriageGrowthMeasurement? latestGrowth;
    final recentVisits = <TriageRecentVisit>[];
    var localDosesCompleted = 0;

    for (final vRow in visitRows) {
      try {
        final vJson = jsonDecode(vRow.rawJson) as Map<String, dynamic>;
        final visitDateStr =
            (vJson['visitDate'] as String?) ??
            vRow.visitDate ??
            DateTime.now().toIso8601String();
        final visitDate = DateTime.tryParse(visitDateStr) ?? DateTime.now();

        if (latestGrowth == null &&
            vJson['growthMeasurement'] is Map<String, dynamic>) {
          final g = vJson['growthMeasurement'] as Map<String, dynamic>;
          final weight = (g['weightKg'] as num?)?.toDouble();
          final height = (g['heightCm'] as num?)?.toDouble();
          if (weight != null && height != null) {
            latestGrowth = TriageGrowthMeasurement(
              weightKg: weight,
              heightCm: height,
              visitDate: visitDate,
              headCircumferenceCm: (g['headCircumferenceCm'] as num?)
                  ?.toDouble(),
            );
          }
        }

        final facilityObj = vJson['facility'];
        final facilityName = facilityObj is Map<String, dynamic>
            ? (facilityObj['name'] as String? ?? 'Posyandu')
            : (vJson['facilityName'] as String? ?? 'Posyandu');

        final vaccines = <String>[];
        final imms = vJson['immunizations'];
        if (imms is List) {
          for (final imm in imms.whereType<Map<String, dynamic>>()) {
            final vName =
                (imm['vaccine'] is Map<String, dynamic>
                    ? (imm['vaccine'] as Map<String, dynamic>)['name']
                          as String?
                    : null) ??
                (imm['vaccineName'] as String?) ??
                (imm['vaccineCode'] as String?);
            if (vName != null && vName.isNotEmpty) {
              vaccines.add(vName);
            }
          }
          if ((vJson['status'] as String?) == 'COMMITTED' ||
              vRow.status == 'COMMITTED') {
            localDosesCompleted += imms.length;
          }
        }

        if (recentVisits.length < 5) {
          recentVisits.add(
            TriageRecentVisit(
              id: (vJson['id'] as String?) ?? vRow.localId,
              visitDate: visitDate,
              facilityName: facilityName,
              administeredVaccines: vaccines,
            ),
          );
        }
      } catch (_) {
        // Skip malformed cached visit row.
      }
    }

    // Prefer cached immunization status or triage snapshot for server-computed status.
    TriageImmunizationStatus? cachedStatus;
    final cachedImmJson = await _readReadCache(
      'immunization_status_${detail.id}',
    );
    if (cachedImmJson != null) {
      try {
        final immStatus = ImmunizationStatus.fromJson(cachedImmJson);
        cachedStatus = TriageImmunizationStatus(
          childId: detail.id,
          childOverallStatus: immStatus.childOverallStatus,
          dosesCompleted:
              immStatus.seriesCompletion?.completedSeries ??
              localDosesCompleted,
          vaccines: immStatus.vaccines,
          overdueDoses: immStatus.overdueDoses,
          nextDueDoses: immStatus.nextDueDoses,
          seriesCompletion: immStatus.seriesCompletion,
        );
      } catch (_) {}
    }
    if (cachedStatus == null) {
      final cachedTriageJson = await _readReadCache('triage:$normalizedId');
      if (cachedTriageJson != null) {
        try {
          final parsed = ClinicalTriage.fromJson(cachedTriageJson);
          cachedStatus = parsed.immunizationStatus;
        } catch (_) {}
      }
    }

    return ClinicalTriage(
      id: detail.id,
      name: detail.name,
      sex: detail.sex,
      dateOfBirth: detail.dateOfBirth,
      medicalRecordId: detail.medicalRecordId,
      active: detail.active,
      wilayah: detail.wilayah,
      bloodType: detail.bloodType,
      disability: detail.disability,
      guardians: detail.guardians
          .map(
            (g) => TriageGuardian(
              id: g.id,
              name: g.name,
              relationship: g.relationshipType.toWire(),
              phone: g.phone,
            ),
          )
          .toList(),
      latestGrowthMeasurement: latestGrowth,
      recentVisits: recentVisits,
      immunizationStatus:
          cachedStatus ??
          TriageImmunizationStatus(
            childId: detail.id,
            childOverallStatus: ChildOverallStatus.upToDate,
            dosesCompleted: localDosesCompleted,
          ),
    );
  }

  Future<void> _writeReadCache(String key, Map<String, dynamic> data) async {
    await _db!
        .into(_db.readCache)
        .insertOnConflictUpdate(
          ReadCacheCompanion.insert(
            cacheKey: key,
            payloadJson: jsonEncode(data),
            fetchedAt: DateTime.now(),
          ),
        );
  }

  Future<Map<String, dynamic>?> _readReadCache(String key) async {
    final row = await (_db!.select(
      _db.readCache,
    )..where((t) => t.cacheKey.equals(key))).getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.payloadJson);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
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
    currentUserId: () {
      final session = ref.read(sessionProvider);
      return session is SessionAuthenticated ? session.user.id : '';
    },
    onOutboxEnqueued: () {
      ref.read(syncEngineProvider.notifier).refreshCounts();
    },
  );
});
