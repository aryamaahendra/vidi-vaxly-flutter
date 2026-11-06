import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/features/schedules/data/models/posyandu_schedule.dart';
import 'package:my_app/features/schedules/data/repositories/posyandu_schedules_repository.dart';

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

  @override
  Future<PaginatedPosyanduSchedules> getSchedules({
    int page = 1,
    int pageSize = 15,
    PosyanduScheduleStatus? status,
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
