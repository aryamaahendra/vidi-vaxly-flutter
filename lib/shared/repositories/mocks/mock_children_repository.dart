import '../../../core/errors/app_exception.dart';
import '../../models/child_detail.dart';
import '../../models/child_guardian.dart';
import '../../models/child_list_item.dart';
import '../../models/child_registration_result.dart';
import '../../models/child_update_result.dart';
import '../../models/clinical_triage.dart';
import '../../models/create_child_request.dart';
import '../../models/immunization_status.dart';
import '../../models/paginated_children.dart';
import '../../models/update_child_request.dart';
import '../children_repository.dart';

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
    CreateChildRequest request, {
    bool forceOutbox = false,
    String? idempotencyKey,
  }) async {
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
  Future<ChildUpdateResult> updateChild(
    String id,
    UpdateChildRequest request, {
    bool forceOutbox = false,
  }) async {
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
    final cleared = request.clearedFields;
    final updated = ChildDetail(
      id: current.id,
      name: request.name ?? current.name,
      nik: cleared.contains('nik') ? null : (request.nik ?? current.nik),
      placeOfBirth: cleared.contains('placeOfBirth')
          ? null
          : (request.placeOfBirth ?? current.placeOfBirth),
      dateOfBirth: request.dateOfBirth ?? current.dateOfBirth,
      sex: request.sex ?? current.sex,
      bloodType: cleared.contains('bloodType')
          ? null
          : (request.bloodType ?? current.bloodType),
      medicalRecordId: current.medicalRecordId,
      disability: cleared.contains('disability')
          ? null
          : (request.disability ?? current.disability),
      contraindicationNotes: cleared.contains('contraindicationNotes')
          ? null
          : (request.contraindicationNotes ?? current.contraindicationNotes),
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
    return ChildUpdateResult(child: updated, queuedOffline: forceOutbox);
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
  Future<TriageLookupOutcome> lookupTriageOutcome(
    String medicalRecordId,
  ) async {
    final triage = await lookupTriage(medicalRecordId);
    return triage != null
        ? TriageOutcomeFound(triage)
        : const TriageOutcomeNotFound(isOfflineMiss: false);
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
