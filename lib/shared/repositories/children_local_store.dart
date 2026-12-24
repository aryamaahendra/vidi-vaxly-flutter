import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/database/app_database.dart';
import '../../core/errors/app_exception.dart';
import '../../core/sync/offline_read_helper.dart';
import '../../core/sync/sync_constants.dart';
import '../../core/utils/uuid_utils.dart';
import '../models/child_detail.dart';
import '../models/child_guardian.dart';
import '../models/child_list_item.dart';
import '../models/child_registration_result.dart';
import '../models/clinical_triage.dart';
import '../models/create_child_request.dart';
import '../models/immunization_status.dart';
import '../models/paginated_children.dart';
import '../models/update_child_request.dart';

/// Local Drift persistence, offline triage assembly, and Sync Outbox queueing
/// collaborator for [ChildrenRepository].
class ChildrenLocalStore {
  const ChildrenLocalStore(this.db);

  final AppDatabase db;

  /// Filters [rows] by search and clinical roster criteria, batch-loading
  /// missing `read_cache` immunization statuses in a single query.
  Future<List<ChildListItem>> _filterChildrenRows(
    List<CachedChildrenData> rows, {
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    String? guardianProfileId,
    ChildOverallStatus? immunizationStatus,
  }) async {
    final query = search?.trim().toLowerCase() ?? '';
    final trimmedFacilityId = facilityId?.trim();
    final trimmedWilayahId = wilayahId?.trim();
    final trimmedGuardianId = guardianProfileId?.trim();

    final candidates = <({ChildListItem item, ChildOverallStatus? status})>[];
    final missingStatusKeys = <String>[];

    for (final r in rows) {
      if (query.isNotEmpty) {
        final matchesQuery =
            r.fullName.toLowerCase().contains(query) ||
            (r.nik?.toLowerCase().contains(query) ?? false) ||
            (r.medicalRecordId?.toLowerCase().contains(query) ?? false);
        if (!matchesQuery) continue;
      }

      final rawMap = jsonDecode(r.rawJson) as Map<String, dynamic>;
      final item = ChildListItem.fromJson(rawMap);

      if (sex != null && item.sex != sex) continue;

      if (trimmedWilayahId != null && trimmedWilayahId.isNotEmpty) {
        final rowWilayahId = r.wilayahId ?? item.wilayah.id;
        if (rowWilayahId != trimmedWilayahId) continue;
      }

      if (trimmedFacilityId != null && trimmedFacilityId.isNotEmpty) {
        final rowFacilityId =
            (rawMap['facilityId'] as String?) ??
            (rawMap['facility'] is Map<String, dynamic>
                ? (rawMap['facility'] as Map<String, dynamic>)['id'] as String?
                : null);
        if (rowFacilityId != null && rowFacilityId != trimmedFacilityId) {
          continue;
        }
      }

      if (trimmedGuardianId != null && trimmedGuardianId.isNotEmpty) {
        final hasGuardian = item.guardians.any(
          (g) => g.id == trimmedGuardianId,
        );
        if (!hasGuardian) continue;
      }

      ChildOverallStatus? resolvedStatus;
      if (immunizationStatus != null) {
        final rawRosterStatus = item.immunizationStatus?.childOverallStatus;
        resolvedStatus = rawRosterStatus != null
            ? ChildOverallStatus.fromString(rawRosterStatus)
            : null;
        if (resolvedStatus == null) {
          missingStatusKeys.add('immunization_status_${item.id}');
        }
      }

      candidates.add((item: item, status: resolvedStatus));
    }

    final cachedStatuses =
        immunizationStatus != null && missingStatusKeys.isNotEmpty
        ? await lookupReadCacheBatch(db, cacheKeys: missingStatusKeys)
        : const <String, Map<String, dynamic>>{};

    final filtered = <ChildListItem>[];
    for (final candidate in candidates) {
      if (immunizationStatus != null) {
        var resolvedStatus = candidate.status;
        if (resolvedStatus == null) {
          final payload =
              cachedStatuses['immunization_status_${candidate.item.id}'];
          if (payload != null) {
            try {
              resolvedStatus = ImmunizationStatus.fromJson(payload)
                  .childOverallStatus;
            } catch (_) {}
          }
        }
        if (resolvedStatus != immunizationStatus) continue;
      }
      filtered.add(candidate.item);
    }

    filtered.sort((a, b) {
      final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
    return filtered;
  }

  /// Lists cached children filtered by [search], [sex], [facilityId],
  /// [wilayahId], [guardianProfileId], and [immunizationStatus].
  Future<PaginatedChildren> getChildren({
    required int page,
    required int pageSize,
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    String? guardianProfileId,
    ChildOverallStatus? immunizationStatus,
  }) async {
    final rows = await db.select(db.cachedChildren).get();
    final filtered = await _filterChildrenRows(
      rows,
      search: search,
      sex: sex,
      facilityId: facilityId,
      wilayahId: wilayahId,
      guardianProfileId: guardianProfileId,
      immunizationStatus: immunizationStatus,
    );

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

  /// Merges local provisional children (on `page == 1`) and overlays pending
  /// local demographic edits onto online [server] items without write-through.
  Future<PaginatedChildren> mergeOnlineChildren(
    PaginatedChildren server, {
    required int page,
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    String? guardianProfileId,
    ChildOverallStatus? immunizationStatus,
  }) async {
    final pendingOps =
        await (db.select(db.syncOutbox)..where(
              (t) =>
                  t.status.isIn(OutboxStatus.activeStatuses) &
                  t.type.isIn(const [
                    OutboxOpType.createChild,
                    OutboxOpType.updateChild,
                  ]),
            ))
            .get();

    final pendingIds = <String>{};
    for (final op in pendingOps) {
      if (op.targetServerId != null && op.targetServerId!.isNotEmpty) {
        pendingIds.add(op.targetServerId!);
      }
      if (op.targetClientId != null && op.targetClientId!.isNotEmpty) {
        pendingIds.add(op.targetClientId!);
      }
    }

    final pendingById = <String, ChildListItem>{};
    if (pendingIds.isNotEmpty) {
      final pendingRows =
          await (db.select(db.cachedChildren)..where(
                (t) =>
                    t.localId.isIn(pendingIds) |
                    t.serverId.isIn(pendingIds) |
                    t.clientId.isIn(pendingIds),
              ))
              .get();
      for (final row in pendingRows) {
        try {
          final item = ChildListItem.fromJson(
            jsonDecode(row.rawJson) as Map<String, dynamic>,
          );
          pendingById[row.localId] = item;
          if (row.serverId != null) pendingById[row.serverId!] = item;
          if (row.clientId != null) pendingById[row.clientId!] = item;
        } catch (_) {}
      }
    }

    var provisionalItems = const <ChildListItem>[];
    if (page == 1) {
      final provisionalRows =
          await (db.select(db.cachedChildren)..where(
                (t) => t.isProvisional.equals(true) | t.serverId.isNull(),
              ))
              .get();
      if (provisionalRows.isNotEmpty) {
        provisionalItems = await _filterChildrenRows(
          provisionalRows,
          search: search,
          sex: sex,
          facilityId: facilityId,
          wilayahId: wilayahId,
          guardianProfileId: guardianProfileId,
          immunizationStatus: immunizationStatus,
        );
      }
    }

    // Batch-resolve empty Wilayah names written by offline child creates/edits.
    final missingWilayahIds = <String>{
      for (final item in pendingById.values)
        if (item.wilayah.name.isEmpty && item.wilayah.id.isNotEmpty)
          item.wilayah.id,
      for (final item in provisionalItems)
        if (item.wilayah.name.isEmpty && item.wilayah.id.isNotEmpty)
          item.wilayah.id,
    };
    final wilayahNames = <String, String>{};
    if (missingWilayahIds.isNotEmpty) {
      final wRows = await (db.select(
        db.cachedWilayah,
      )..where((t) => t.id.isIn(missingWilayahIds))).get();
      for (final w in wRows) {
        if (w.name.isNotEmpty) wilayahNames[w.id] = w.name;
      }
    }

    ChildWilayahSummary resolveWilayah(ChildWilayahSummary w) {
      if (w.name.isNotEmpty) return w;
      final resolved = wilayahNames[w.id];
      if (resolved == null) return w;
      return ChildWilayahSummary(
        id: w.id,
        name: resolved,
        code: w.code,
        level: w.level,
      );
    }

    final seenIds = <String>{};
    final mergedServerItems = <ChildListItem>[];
    for (final serverItem in server.items) {
      seenIds.add(serverItem.id);
      if (serverItem.clientId != null) seenIds.add(serverItem.clientId!);

      final localOverride =
          pendingById[serverItem.id] ??
          (serverItem.clientId != null
              ? pendingById[serverItem.clientId!]
              : null);
      if (localOverride == null) {
        mergedServerItems.add(serverItem);
      } else {
        // Overlay local demographic edits while keeping server roster metrics.
        mergedServerItems.add(
          ChildListItem(
            id: serverItem.id,
            name: localOverride.name,
            medicalRecordId: serverItem.medicalRecordId,
            dateOfBirth: localOverride.dateOfBirth,
            sex: localOverride.sex,
            wilayah: resolveWilayah(localOverride.wilayah),
            guardians: localOverride.guardians.isNotEmpty
                ? localOverride.guardians
                : serverItem.guardians,
            immunizationStatus: serverItem.immunizationStatus,
            lastVisitDate: serverItem.lastVisitDate,
            latestGrowthMeasurement: serverItem.latestGrowthMeasurement,
            version: serverItem.version,
            clientId: serverItem.clientId ?? localOverride.clientId,
            isProvisional: serverItem.isProvisional,
          ),
        );
      }
    }

    final prepended = <ChildListItem>[];
    for (final prov in provisionalItems) {
      if (seenIds.contains(prov.id) ||
          (prov.clientId != null && seenIds.contains(prov.clientId!))) {
        continue;
      }
      final resolvedWilayah = resolveWilayah(prov.wilayah);
      prepended.add(
        resolvedWilayah == prov.wilayah
            ? prov
            : ChildListItem(
                id: prov.id,
                name: prov.name,
                medicalRecordId: prov.medicalRecordId,
                dateOfBirth: prov.dateOfBirth,
                sex: prov.sex,
                wilayah: resolvedWilayah,
                guardians: prov.guardians,
                immunizationStatus: prov.immunizationStatus,
                lastVisitDate: prov.lastVisitDate,
                latestGrowthMeasurement: prov.latestGrowthMeasurement,
                version: prov.version,
                clientId: prov.clientId,
                isProvisional: prov.isProvisional,
              ),
      );
    }

    if (prepended.isEmpty) {
      return PaginatedChildren(
        items: mergedServerItems,
        total: server.total,
        page: server.page,
        pageSize: server.pageSize,
        totalPages: server.totalPages,
      );
    }

    return PaginatedChildren(
      items: [...prepended, ...mergedServerItems],
      total: server.total + prepended.length,
      page: server.page,
      pageSize: server.pageSize,
      totalPages: server.totalPages,
    );
  }

  /// Loads a single cached [ChildDetail] by local, server, or client ID.
  Future<ChildDetail> getChild(String id) async {
    final row = await _findChildRow(id);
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

  /// Returns the promoted `serverId` for [id] if known in Drift, else `null`.
  Future<String?> resolveServerId(String id) async {
    final childRow = await _findChildRow(id);
    return childRow?.serverId;
  }

  /// Returns true if [id] is a provisional child or has pending outbox work.
  Future<bool> hasPendingOutboxOrProvisional(String id) async {
    final childRow = await _findChildRow(id);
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
    return hasPendingOutboxForChild(db, id);
  }

  /// Upserts a server-confirmed [ChildDetail] into `cached_children`.
  Future<void> upsertChild(ChildDetail child) async {
    await db.transaction(() async {
      final matches =
          await (db.select(db.cachedChildren)..where(
                (t) =>
                    t.serverId.equals(child.id) |
                    t.localId.equals(child.id) |
                    (child.clientId != null
                        ? (t.clientId.equals(child.clientId!) |
                              t.localId.equals(child.clientId!))
                        : const Constant(false)),
              ))
              .get();

      CachedChildrenData? existing;
      if (matches.isNotEmpty) {
        existing = matches.firstWhere(
          (r) => r.serverId == child.id,
          orElse: () => matches.first,
        );
        if (matches.length > 1) {
          final duplicateLocalIds = matches
              .where((r) => r.localId != existing!.localId)
              .map((r) => r.localId)
              .toList();
          if (duplicateLocalIds.isNotEmpty) {
            await (db.delete(
              db.cachedChildren,
            )..where((t) => t.localId.isIn(duplicateLocalIds))).go();
          }
        }
      }

      final resolvedLocalId = existing?.localId ?? child.id;
      final resolvedClientId = existing?.clientId ?? child.clientId;
      final rawMap = <String, dynamic>{
        'id': child.id,
        'clientId': ?resolvedClientId,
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
              localId: resolvedLocalId,
              serverId: Value(child.id),
              clientId: Value(resolvedClientId),
              medicalRecordId: Value(child.medicalRecordId),
              nik: Value(child.nik),
              fullName: child.name,
              wilayahId: Value(child.wilayah.id),
              version: Value(child.version),
              isProvisional: Value(child.isProvisional),
              rawJson: jsonEncode(rawMap),
            ),
          );
    });
  }

  /// Persists a provisional child and enqueues `create_child` atomically.
  Future<ChildRegistrationResult> createChildOffline(
    CreateChildRequest request, {
    required String userId,
    String? idempotencyKey,
  }) async {
    final clientId = UuidUtils.v4();
    // Reuse the direct-request idempotency key so sync/push deduplicates
    // against a child that may have committed before a mid-flight timeout.
    final operationId = idempotencyKey ?? UuidUtils.v4();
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
              userId: userId,
              type: OutboxOpType.createChild,
              targetClientId: Value(clientId),
              payloadJson: jsonEncode(payload),
            ),
          );
    });

    return ChildRegistrationSuccess(child);
  }

  /// Updates the cached child optimistically and enqueues `update_child`.
  Future<ChildDetail> updateChildOffline(
    String id,
    UpdateChildRequest request, {
    required String userId,
  }) async {
    final existing = await _findChildRow(id);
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
          nik: Value(
            request.clearedFields.contains('nik')
                ? null
                : (request.nik ?? existing.nik),
          ),
          wilayahId: Value(request.wilayahId ?? existing.wilayahId),
          rawJson: Value(jsonEncode(rawMap)),
        ),
      );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: operationId,
              userId: userId,
              type: OutboxOpType.updateChild,
              targetClientId: Value(existing.clientId),
              targetServerId: Value(existing.serverId),
              baseVersion: Value(existing.version),
              payloadJson: jsonEncode(reqJson),
            ),
          );
    });

    return ChildDetail.fromJson(rawMap);
  }

  /// Assembles an offline [ClinicalTriage] summary from cached child, visits,
  /// and cached derived snapshots in `read_cache`.
  Future<ClinicalTriage?> lookupTriage(String normalizedId) async {
    final row = await (db.select(
      db.cachedChildren,
    )..where((t) => t.medicalRecordId.equals(normalizedId))).getSingleOrNull();

    if (row == null) {
      final cached = await lookupReadCache(
        db,
        cacheKey: 'triage:$normalizedId',
      );
      if (cached != null) {
        try {
          return ClinicalTriage.fromJson(cached.payload);
        } catch (_) {}
      }
      return null;
    }

    final detail = ChildDetail.fromJson(
      jsonDecode(row.rawJson) as Map<String, dynamic>,
    );

    final visitRows =
        await (db.select(db.cachedVisits)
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
      } catch (_) {}
    }

    final cachedStatus = await _loadCachedTriageStatus(
      detail.id,
      normalizedId,
      localDosesCompleted,
    );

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
      contraindications: detail.contraindicationNotes,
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
            childOverallStatus: null,
            dosesCompleted: localDosesCompleted,
          ),
    );
  }

  Future<TriageImmunizationStatus?> _loadCachedTriageStatus(
    String childId,
    String normalizedId,
    int localDosesCompleted,
  ) async {
    final cachedImm = await lookupReadCache(
      db,
      cacheKey: 'immunization_status_$childId',
    );
    if (cachedImm != null) {
      try {
        final immStatus = ImmunizationStatus.fromJson(cachedImm.payload);
        // Never mix seriesCompletion.completedSeries into dosesCompleted.
        final completedFromVaccines = immStatus.vaccines.fold<int>(
          0,
          (sum, v) => sum + v.administeredDoses,
        );
        return TriageImmunizationStatus(
          childId: childId,
          childOverallStatus: immStatus.childOverallStatus,
          dosesCompleted: immStatus.vaccines.isNotEmpty
              ? completedFromVaccines
              : localDosesCompleted,
          vaccines: immStatus.vaccines,
          overdueDoses: immStatus.overdueDoses,
          nextDueDoses: immStatus.nextDueDoses,
          seriesCompletion: immStatus.seriesCompletion,
        );
      } catch (_) {}
    }
    final cachedTriage = await lookupReadCache(
      db,
      cacheKey: 'triage:$normalizedId',
    );
    if (cachedTriage != null) {
      try {
        return ClinicalTriage.fromJson(cachedTriage.payload).immunizationStatus;
      } catch (_) {}
    }
    return null;
  }

  Future<CachedChildrenData?> _findChildRow(String id) async {
    final rows =
        await (db.select(db.cachedChildren)..where(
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
}
