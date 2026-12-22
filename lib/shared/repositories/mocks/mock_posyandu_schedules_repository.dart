import '../../../core/errors/app_exception.dart';
import '../../../core/utils/date_utils.dart';
import '../../models/posyandu_schedule.dart';
import '../posyandu_schedules_repository.dart';

class MockPosyanduSchedulesRepository extends PosyanduSchedulesRepository {
  MockPosyanduSchedulesRepository() : super();

  late final DateTime _today = toUtcMidnight(DateTime.now());

  late final List<PosyanduScheduleListItem> _schedules = [
    PosyanduScheduleListItem(
      id: 'sch_mock_today_1',
      facilityId: 'fac_posyandu_melati',
      facilityName: 'Posyandu Melati',
      scheduledDate: _today,
      startTime: '08:30',
      endTime: '11:30',
      status: PosyanduScheduleStatus.today,
      notes: 'Morning session for Desa Kabobona infants and toddlers.',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      staff: const [
        ScheduleStaff(
          id: 'usr_staff_1',
          name: 'Bidan Siti Rahma',
          email: 'siti@posyandu.id',
          role: 'STAFF',
        ),
      ],
      eligibleChildrenCount: 12,
      servedChildrenCount: 5,
      totalSuggestedDoses: 18,
      vaccineSummary: const [
        ScheduleVaccineSummary(
          vaccineId: 'vac_bcg',
          vaccineName: 'BCG',
          totalSuggestedDoses: 3,
          pendingDoses: 1,
          administeredDoses: 2,
        ),
        ScheduleVaccineSummary(
          vaccineId: 'vac_polio1',
          vaccineName: 'Polio 1',
          totalSuggestedDoses: 5,
          pendingDoses: 2,
          administeredDoses: 3,
        ),
      ],
    ),
    PosyanduScheduleListItem(
      id: 'sch_mock_upcoming_1',
      facilityId: 'fac_posyandu_mawar',
      facilityName: 'Posyandu Mawar',
      scheduledDate: _today.add(const Duration(days: 2)),
      startTime: '09:00',
      endTime: '12:00',
      status: PosyanduScheduleStatus.upcoming,
      notes: 'Monthly routine immunization session.',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      staff: const [
        ScheduleStaff(
          id: 'usr_staff_1',
          name: 'Bidan Siti Rahma',
          email: 'siti@posyandu.id',
          role: 'STAFF',
        ),
        ScheduleStaff(id: 'usr_staff_2', name: 'Kader Nurlina', role: 'STAFF'),
      ],
      eligibleChildrenCount: 15,
      servedChildrenCount: 0,
      totalSuggestedDoses: 22,
      vaccineSummary: const [
        ScheduleVaccineSummary(
          vaccineId: 'vac_dpt1',
          vaccineName: 'DPT-HB-Hib 1',
          totalSuggestedDoses: 8,
          pendingDoses: 8,
          administeredDoses: 0,
        ),
      ],
    ),
    PosyanduScheduleListItem(
      id: 'sch_mock_completed_1',
      facilityId: 'fac_posyandu_melati',
      facilityName: 'Posyandu Melati',
      scheduledDate: _today.subtract(const Duration(days: 7)),
      startTime: '08:00',
      endTime: '11:00',
      status: PosyanduScheduleStatus.completed,
      notes: 'Successfully served all attended children.',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      staff: const [
        ScheduleStaff(
          id: 'usr_staff_1',
          name: 'Bidan Siti Rahma',
          email: 'siti@posyandu.id',
          role: 'STAFF',
        ),
      ],
      eligibleChildrenCount: 10,
      servedChildrenCount: 9,
      totalSuggestedDoses: 15,
      vaccineSummary: const [
        ScheduleVaccineSummary(
          vaccineId: 'vac_campak',
          vaccineName: 'Campak Rubella',
          totalSuggestedDoses: 6,
          pendingDoses: 0,
          administeredDoses: 6,
        ),
      ],
    ),
  ];

  @override
  Future<PaginatedPosyanduSchedules> getSchedules({
    int page = 1,
    int pageSize = 15,
    PosyanduScheduleQueryStatus? status,
    bool? mySchedules,
    String? facilityId,
    String? search,
  }) async {
    var filtered = List<PosyanduScheduleListItem>.from(_schedules);
    if (status != null && status != PosyanduScheduleQueryStatus.all) {
      filtered = filtered.where((s) => s.status.name == status.name).toList();
    }

    if (mySchedules == true) {
      // Filter to schedules assigned to current user or user's assigned facility
      filtered = filtered.where((s) {
        final matchesStaff = s.staff.any(
          (st) =>
              st.id == 'usr_staff_1' ||
              st.id == 'usr_staff_melati' ||
              st.email == 'siti@posyandu.id',
        );
        final matchesFacility = s.facilityId == 'fac_posyandu_melati';
        return matchesStaff || matchesFacility;
      }).toList();
    }
    if (facilityId != null && facilityId.trim().isNotEmpty) {
      final fId = facilityId.trim().toLowerCase();
      filtered = filtered
          .where((s) => s.facilityId.toLowerCase() == fId)
          .toList();
    }

    if (search != null && search.trim().isNotEmpty) {
      final query = search.trim().toLowerCase();
      filtered = filtered.where((s) {
        final matchesFacility = s.facilityName.toLowerCase().contains(query);
        final matchesWilayah =
            s.wilayahName?.toLowerCase().contains(query) ?? false;
        final matchesStaff = s.staff.any(
          (st) => st.name.toLowerCase().contains(query),
        );
        return matchesFacility || matchesWilayah || matchesStaff;
      }).toList();
    }

    final total = filtered.length;
    final totalPages = (total / pageSize).ceil().clamp(1, 99999);
    final startIndex = (page - 1) * pageSize;
    final pagedItems = startIndex < total
        ? filtered.skip(startIndex).take(pageSize).toList()
        : <PosyanduScheduleListItem>[];

    return PaginatedPosyanduSchedules(
      items: pagedItems,
      total: total,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
    );
  }

  @override
  Future<PosyanduScheduleDetail> getSchedule(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));

    final item = _schedules.where((s) => s.id == id).firstOrNull;
    if (item == null) {
      throw const AppException(
        'Posyandu Schedule not found',
        code: AppErrorCode.notFound,
      );
    }
    // Mock staff conflicts
    final staffConflicts =
        id == 'sch_mock_today_1' || id == 'sch_today_melati_1'
        ? [
            const ScheduleStaffConflict(
              staffId: 'usr_staff_1',
              staffName: 'Bidan Siti Rahma',
              conflictingScheduleId: 'sch_mock_upcoming_1',
              conflictingFacilityName: 'Posyandu Mawar',
              conflictingStartTime: '09:00',
              conflictingEndTime: '12:00',
            ),
          ]
        : <ScheduleStaffConflict>[];

    // Mock eligible children covering PENDING, PARTIAL, SERVED
    final eligibleChildren = [
      EligibleChild(
        id: 'elig_mock_1',
        canonicalChildIdOverride: 'child_mock_1',
        name: 'Ahmad Dahlan',
        medicalRecordId: 'MR-2026-001',
        dateOfBirth: DateTime.utc(2025, 5, 10),
        gender: 'MALE',
        serviceStatus: EligibleChildServiceStatus.pending,
        guardianName: 'Ibu Fatimah',
        guardianPhone: '081234567890',
        guardianRelationship: 'Mother',
        suggestedDoses: [
          SuggestedDose(
            vaccineId: 'vac_polio1',
            vaccineName: 'Polio 1',
            urgency: 'overdue',
            dueDate: DateTime.utc(2026, 10, 15),
          ),
          SuggestedDose(
            vaccineId: 'vac_bcg',
            vaccineName: 'BCG',
            urgency: 'due_on_date',
            dueDate: DateTime.utc(2026, 11, 6),
          ),
        ],
      ),
      EligibleChild(
        id: 'elig_mock_2',
        canonicalChildIdOverride: 'child_mock_2',
        name: 'Nur Aini',
        medicalRecordId: 'MR-2026-002',
        dateOfBirth: DateTime.utc(2024, 8, 20),
        gender: 'FEMALE',
        serviceStatus: EligibleChildServiceStatus.partial,
        guardianName: 'Bapak Rudi',
        guardianPhone: '081298765432',
        guardianRelationship: 'Father',
        suggestedDoses: [
          SuggestedDose(
            vaccineId: 'vac_polio1',
            vaccineName: 'Polio 1',
            urgency: 'due_on_date',
            administeredOnScheduleDate: true,
            administeredDate: DateTime.utc(2026, 11, 6),
          ),
          SuggestedDose(
            vaccineId: 'vac_dpt1',
            vaccineName: 'DPT-HB-Hib 1',
            urgency: 'due_on_date',
            dueDate: DateTime.utc(2026, 11, 6),
          ),
        ],
      ),
      EligibleChild(
        id: 'elig_mock_3',
        canonicalChildIdOverride: 'child_mock_3',
        name: 'Bayu Pratama',
        medicalRecordId: 'MR-2026-003',
        dateOfBirth: DateTime.utc(2025, 2, 1),
        gender: 'MALE',
        serviceStatus: EligibleChildServiceStatus.served,
        guardianName: 'Ibu Ratna',
        guardianPhone: '081333444555',
        guardianRelationship: 'Mother',
        suggestedDoses: [
          SuggestedDose(
            vaccineId: 'vac_bcg',
            vaccineName: 'BCG',
            urgency: 'due_on_date',
            administeredOnScheduleDate: true,
            administeredDate: DateTime.utc(2026, 11, 6),
          ),
        ],
      ),
    ];

    return PosyanduScheduleDetail(
      id: item.id,
      facilityId: item.facilityId,
      facilityName: item.facilityName,
      facilityCode: 'POS-01',
      facilityAddress: 'Dusun 1, RT 02, Desa Kabobona',
      scheduledDate: item.scheduledDate,
      startTime: item.startTime,
      endTime: item.endTime,
      status: item.status,
      notes: item.notes,
      active: item.active,
      wilayahId: item.wilayahId,
      wilayahName: item.wilayahName,
      staff: item.staff,
      staffConflicts: staffConflicts,
      vaccineSummary: item.vaccineSummary,
      eligibleChildrenCount: eligibleChildren.length,
      servedChildrenCount: eligibleChildren
          .where((c) => c.serviceStatus == EligibleChildServiceStatus.served)
          .length,
      totalSuggestedDoses: eligibleChildren.fold<int>(
        0,
        (acc, c) => acc + c.suggestedDoses.length,
      ),
      eligibleChildren: eligibleChildren,
    );
  }
}

/// Provides [PosyanduSchedulesRepository], switching to [MockPosyanduSchedulesRepository]
/// when [AppConfig.useMockAuth] is true.
