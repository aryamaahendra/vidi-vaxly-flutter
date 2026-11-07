import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../models/posyandu_schedule.dart';

/// Repository handling Posyandu Schedules (`GET /api/v1/posyandu-schedules`).
class PosyanduSchedulesRepository {
  PosyanduSchedulesRepository({this.apiClient});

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

  /// Lists paginated Posyandu Schedules.
  ///
  /// Conforms strictly to OpenAPI v1.1.0 parameters:
  /// `page`, `pageSize`, `status`, `mySchedules`, `facilityId`, `search`.
  Future<PaginatedPosyanduSchedules> getSchedules({
    int page = 1,
    int pageSize = 15,
    PosyanduScheduleQueryStatus? status,
    bool? mySchedules,
    String? facilityId,
    String? search,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (status != null) 'status': status.toWire(),
        ...?mySchedules == null ? null : {'mySchedules': mySchedules},
        if (facilityId != null && facilityId.trim().isNotEmpty)
          'facilityId': facilityId.trim(),
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      };

      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.posyanduSchedulesEndpoint,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      return PaginatedPosyanduSchedules.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  /// Fetches a single Posyandu Schedule with complete details (`GET /api/v1/posyandu-schedules/{id}`).
  Future<PosyanduScheduleDetail> getSchedule(String id) async {
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.posyanduScheduleDetailEndpoint(id),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Schedule not found',
          code: AppErrorCode.notFound,
        );
      }

      return PosyanduScheduleDetail.fromJson(data);
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}

/// Simulated mock implementation of [PosyanduSchedulesRepository] for offline demo mode (`USE_MOCK_AUTH=true`).
class MockPosyanduSchedulesRepository extends PosyanduSchedulesRepository {
  MockPosyanduSchedulesRepository() : super();

  final List<PosyanduScheduleListItem> _schedules = [
    PosyanduScheduleListItem(
      id: 'sch_mock_today_1',
      facilityId: 'fac_posyandu_melati',
      facilityName: 'Posyandu Melati',
      scheduledDate: DateTime.utc(2026, 11, 6),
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
      scheduledDate: DateTime.utc(2026, 11, 10),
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
      scheduledDate: DateTime.utc(2026, 10, 24),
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
final posyanduSchedulesRepositoryProvider =
    Provider<PosyanduSchedulesRepository>((ref) {
      if (AppConfig.useMockAuth) {
        return MockPosyanduSchedulesRepository();
      }
      return PosyanduSchedulesRepository(
        apiClient: ref.watch(apiClientProvider),
      );
    });
