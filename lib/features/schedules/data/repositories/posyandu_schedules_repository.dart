import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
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
    PosyanduScheduleStatus? status,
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
    PosyanduScheduleStatus? status,
    bool? mySchedules,
    String? facilityId,
    String? search,
  }) async {
    var filtered = List<PosyanduScheduleListItem>.from(_schedules);
    if (status != null) {
      filtered = filtered.where((s) => s.status == status).toList();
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
