import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';
import 'package:my_app/shared/repositories/posyandu_schedules_repository.dart';

/// Test fake for [PosyanduSchedulesRepository] providing controllable in-memory data,
/// recorded query parameters, and error simulation.
class FakePosyanduSchedulesRepository implements PosyanduSchedulesRepository {
  FakePosyanduSchedulesRepository({
    this.apiClient,
    this.schedulesResponse,
    this.shouldFail = false,
    this.failureException,
  });

  @override
  final ApiClient? apiClient;

  PaginatedPosyanduSchedules? schedulesResponse;
  bool shouldFail;
  Exception? failureException;

  int getSchedulesCallCount = 0;
  final List<Map<String, dynamic>> recordedQueries = [];

  static final defaultSchedule = PosyanduScheduleListItem(
    id: 'sch_fake_1',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Melati',
    scheduledDate: DateTime.utc(2026, 11, 6),
    startTime: '08:00',
    endTime: '11:00',
    status: PosyanduScheduleStatus.today,
    notes: 'Morning session notes',
    wilayahId: 'wil_1',
    wilayahName: 'Desa Kabobona',
    staff: const [
      ScheduleStaff(
        id: 'usr_staff_1',
        name: 'Bidan Siti',
        email: 'siti@posyandu.id',
        role: 'STAFF',
      ),
    ],
    eligibleChildrenCount: 12,
    servedChildrenCount: 5,
    totalSuggestedDoses: 18,
  );

  PosyanduScheduleDetail? scheduleDetailResponse;
  int getScheduleCallCount = 0;
  String? lastRequestedScheduleId;

  static PosyanduScheduleDetail defaultDetail = PosyanduScheduleDetail(
    id: 'sch_fake_1',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Melati',
    facilityCode: 'POS-001',
    facilityAddress: 'Jl. Kenanga No. 1',
    scheduledDate: DateTime.utc(2026, 11, 6),
    startTime: '08:00',
    endTime: '11:00',
    status: PosyanduScheduleStatus.today,
    notes: 'Morning session notes',
    wilayahId: 'wil_1',
    wilayahName: 'Desa Kabobona',
    staff: const [
      ScheduleStaff(
        id: 'usr_staff_1',
        name: 'Bidan Siti',
        email: 'siti@posyandu.id',
        role: 'STAFF',
      ),
    ],
    staffConflicts: const [
      ScheduleStaffConflict(
        staffId: 'usr_staff_1',
        staffName: 'Bidan Siti',
        conflictingScheduleId: 'sch_conflict_1',
        conflictingFacilityName: 'Posyandu Mawar',
        conflictingStartTime: '09:00',
        conflictingEndTime: '12:00',
      ),
    ],
    vaccineSummary: const [
      ScheduleVaccineSummary(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio 1',
        totalSuggestedDoses: 5,
        pendingDoses: 3,
        administeredDoses: 2,
      ),
    ],
    eligibleChildrenCount: 3,
    servedChildrenCount: 1,
    totalSuggestedDoses: 4,
    eligibleChildren: [
      EligibleChild(
        id: 'elig_fake_1',
        canonicalChildIdOverride: 'child_1',
        name: 'Ahmad Dahlan',
        medicalRecordId: 'MR-001',
        dateOfBirth: DateTime.utc(2025, 1, 10),
        gender: 'MALE',
        serviceStatus: EligibleChildServiceStatus.pending,
        guardianName: 'Ibu Fatimah',
        guardianPhone: '081234567890',
        guardianRelationship: 'Mother',
        suggestedDoses: [
          SuggestedDose(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio 1',
            urgency: 'overdue',
            dueDate: DateTime.utc(2026, 10, 1),
          ),
        ],
      ),
      EligibleChild(
        id: 'elig_fake_2',
        canonicalChildIdOverride: 'child_2',
        name: 'Nur Aini',
        medicalRecordId: 'MR-002',
        dateOfBirth: DateTime.utc(2024, 6, 15),
        gender: 'FEMALE',
        serviceStatus: EligibleChildServiceStatus.partial,
        guardianName: 'Bapak Rudi',
        guardianPhone: '081298765432',
        guardianRelationship: 'Father',
        suggestedDoses: const [
          SuggestedDose(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio 1',
            urgency: 'due_on_date',
            administeredOnScheduleDate: true,
          ),
        ],
      ),
      EligibleChild(
        id: 'elig_fake_3',
        canonicalChildIdOverride: 'child_3',
        name: 'Bayu Pratama',
        medicalRecordId: 'MR-003',
        dateOfBirth: DateTime.utc(2025, 3, 5),
        gender: 'MALE',
        serviceStatus: EligibleChildServiceStatus.served,
        guardianName: 'Ibu Ratna',
        guardianPhone: '081333444555',
        guardianRelationship: 'Mother',
        suggestedDoses: const [
          SuggestedDose(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio 1',
            urgency: 'due_on_date',
            administeredOnScheduleDate: true,
          ),
        ],
      ),
    ],
  );

  @override
  Future<PosyanduScheduleDetail> getSchedule(String id) async {
    getScheduleCallCount++;
    lastRequestedScheduleId = id;

    if (shouldFail) {
      throw failureException ??
          Exception('FakePosyanduSchedulesRepository failed');
    }

    return scheduleDetailResponse ?? defaultDetail;
  }

  @override
  Future<PaginatedPosyanduSchedules> getSchedules({
    int page = 1,
    int pageSize = 15,
    PosyanduScheduleQueryStatus? status,
    bool? mySchedules,
    String? facilityId,
    String? search,
  }) async {
    getSchedulesCallCount++;
    recordedQueries.add({
      'page': page,
      'pageSize': pageSize,
      'status': status,
      'mySchedules': mySchedules,
      'facilityId': facilityId,
      'search': search,
    });

    if (shouldFail) {
      throw failureException ??
          Exception('FakePosyanduSchedulesRepository failed');
    }

    if (schedulesResponse != null) {
      return schedulesResponse!;
    }

    return PaginatedPosyanduSchedules(
      items: [defaultSchedule],
      total: 1,
      page: page,
      pageSize: pageSize,
      totalPages: 1,
    );
  }
}
