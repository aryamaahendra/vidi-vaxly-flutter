import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/features/home/presentation/providers/dashboard_providers.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/clinical_events_provider.dart';

import '../../helpers/fake_posyandu_schedules_repository.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('dashboardUpcomingSchedulesProvider', () {
    late FakePosyanduSchedulesRepository fakeRepo;

    const staffUser = CurrentUser(
      id: 'usr_staff_1',
      name: 'Bidan Siti',
      email: 'siti@posyandu.id',
      role: UserRole.staff,
      status: UserStatus.active,
    );

    const adminUser = CurrentUser(
      id: 'usr_admin_1',
      name: 'Admin Budi',
      email: 'budi@puskesmas.id',
      role: UserRole.admin,
      status: UserStatus.active,
    );

    setUp(() {
      fakeRepo = FakePosyanduSchedulesRepository();
    });

    test(
      'throws unauthorized AppException if session is unauthenticated',
      () async {
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith(
              () => TestSessionNotifier(const SessionUnauthenticated()),
            ),
            posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        expect(
          () => container.read(dashboardUpcomingSchedulesProvider.future),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.unauthorized,
            ),
          ),
        );
      },
    );

    test(
      'fetches TODAY and UPCOMING concurrently with mySchedules=true for STAFF',
      () async {
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith(
              () => TestSessionNotifier(const SessionAuthenticated(staffUser)),
            ),
            posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        final result = await container.read(
          dashboardUpcomingSchedulesProvider.future,
        );

        expect(result, isNotNull);
        expect(fakeRepo.getSchedulesCallCount, 2);
        expect(
          fakeRepo.recordedQueries.any(
            (q) =>
                q['status'] == PosyanduScheduleQueryStatus.today &&
                q['mySchedules'] == true &&
                q['page'] == 1 &&
                q['pageSize'] == 50,
          ),
          isTrue,
        );
        expect(
          fakeRepo.recordedQueries.any(
            (q) =>
                q['status'] == PosyanduScheduleQueryStatus.upcoming &&
                q['mySchedules'] == true &&
                q['page'] == 1 &&
                q['pageSize'] == 50,
          ),
          isTrue,
        );
      },
    );

    test('fetches with mySchedules=false for ADMIN', () async {
      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(adminUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(dashboardUpcomingSchedulesProvider.future);

      expect(fakeRepo.getSchedulesCallCount, 2);
      expect(
        fakeRepo.recordedQueries.every((q) => q['mySchedules'] == false),
        isTrue,
      );
    });

    test('orders TODAY sessions before UPCOMING sessions', () async {
      final todayItem = PosyanduScheduleListItem(
        id: 'sch_today_1',
        facilityId: 'fac_1',
        facilityName: 'Posyandu Melati',
        scheduledDate: DateTime.utc(2026, 11, 6),
        startTime: '08:00',
        status: PosyanduScheduleStatus.today,
      );
      final upcomingItem = PosyanduScheduleListItem(
        id: 'sch_up_1',
        facilityId: 'fac_2',
        facilityName: 'Posyandu Mawar',
        scheduledDate: DateTime.utc(2026, 11, 10),
        startTime: '09:00',
        status: PosyanduScheduleStatus.upcoming,
      );

      final customRepo = _CustomSchedulesRepo(
        todaySchedules: [todayItem],
        upcomingSchedules: [upcomingItem],
      );

      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(staffUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(customRepo),
        ],
      );
      addTearDown(container.dispose);

      final schedules = await container.read(
        dashboardUpcomingSchedulesProvider.future,
      );
      expect(schedules.length, 2);
      expect(schedules.first.id, 'sch_today_1');
      expect(schedules.last.id, 'sch_up_1');
    });

    test('deduplicates sessions by id without capping at 5 items', () async {
      final sharedItem = PosyanduScheduleListItem(
        id: 'sch_shared_1',
        facilityId: 'fac_1',
        facilityName: 'Posyandu Melati',
        scheduledDate: DateTime.utc(2026, 11, 6),
        startTime: '08:00',
        status: PosyanduScheduleStatus.today,
      );
      final todayItems = [
        sharedItem,
        PosyanduScheduleListItem(
          id: 'sch_today_2',
          facilityId: 'fac_1',
          facilityName: 'Posyandu Melati',
          scheduledDate: DateTime.utc(2026, 11, 6),
          startTime: '09:00',
          status: PosyanduScheduleStatus.today,
        ),
        PosyanduScheduleListItem(
          id: 'sch_today_3',
          facilityId: 'fac_1',
          facilityName: 'Posyandu Melati',
          scheduledDate: DateTime.utc(2026, 11, 6),
          startTime: '10:00',
          status: PosyanduScheduleStatus.today,
        ),
      ];
      final upcomingItems = [
        sharedItem, // duplicate
        PosyanduScheduleListItem(
          id: 'sch_up_2',
          facilityId: 'fac_2',
          facilityName: 'Posyandu Mawar',
          scheduledDate: DateTime.utc(2026, 11, 8),
          startTime: '08:00',
          status: PosyanduScheduleStatus.upcoming,
        ),
        PosyanduScheduleListItem(
          id: 'sch_up_3',
          facilityId: 'fac_2',
          facilityName: 'Posyandu Mawar',
          scheduledDate: DateTime.utc(2026, 11, 9),
          startTime: '08:00',
          status: PosyanduScheduleStatus.upcoming,
        ),
        PosyanduScheduleListItem(
          id: 'sch_up_4',
          facilityId: 'fac_2',
          facilityName: 'Posyandu Mawar',
          scheduledDate: DateTime.utc(2026, 11, 10),
          startTime: '08:00',
          status: PosyanduScheduleStatus.upcoming,
        ),
      ];

      final customRepo = _CustomSchedulesRepo(
        todaySchedules: todayItems,
        upcomingSchedules: upcomingItems,
      );

      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(staffUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(customRepo),
        ],
      );
      addTearDown(container.dispose);

      final schedules = await container.read(
        dashboardUpcomingSchedulesProvider.future,
      );
      // 3 today + 3 unique upcoming = 6 unique items returned for calendar filtering
      expect(schedules.length, 6);
      expect(schedules.map((s) => s.id).toList(), [
        'sch_shared_1',
        'sch_today_2',
        'sch_today_3',
        'sch_up_2',
        'sch_up_3',
        'sch_up_4',
      ]);
    });

    test('refreshes when clinicalEpochProvider increments', () async {
      final customRepo = _CustomSchedulesRepo(
        todaySchedules: [
          PosyanduScheduleListItem(
            id: 'sch_1',
            facilityId: 'fac_1',
            facilityName: 'Posyandu Melati',
            scheduledDate: DateTime.utc(2026, 11, 6),
            startTime: '08:00',
            status: PosyanduScheduleStatus.today,
          ),
        ],
        upcomingSchedules: [],
      );

      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(staffUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(customRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(dashboardUpcomingSchedulesProvider.future);
      expect(customRepo.callCount, 2);

      // Advance clinical epoch
      container.read(clinicalEpochProvider.notifier).notifyMutation();

      // Read again - should trigger new fetches
      await container.read(dashboardUpcomingSchedulesProvider.future);
      expect(customRepo.callCount, 4);
    });

    test('surfaces repository exceptions without retrying', () async {
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        'Failed to load schedules',
        code: AppErrorCode.internalError,
      );

      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(staffUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      expect(
        () => container.read(dashboardUpcomingSchedulesProvider.future),
        throwsA(isA<AppException>()),
      );
    });
  });
}

class _CustomSchedulesRepo extends FakePosyanduSchedulesRepository {
  _CustomSchedulesRepo({
    required this.todaySchedules,
    required this.upcomingSchedules,
  });

  final List<PosyanduScheduleListItem> todaySchedules;
  final List<PosyanduScheduleListItem> upcomingSchedules;
  int callCount = 0;

  @override
  Future<PaginatedPosyanduSchedules> getSchedules({
    int page = 1,
    int pageSize = 15,
    PosyanduScheduleQueryStatus? status,
    bool? mySchedules,
    String? facilityId,
    String? search,
  }) async {
    callCount++;
    recordedQueries.add({
      'page': page,
      'pageSize': pageSize,
      'status': status,
      'mySchedules': mySchedules,
      'facilityId': facilityId,
      'search': search,
    });

    final items = status == PosyanduScheduleQueryStatus.today
        ? todaySchedules
        : upcomingSchedules;

    return PaginatedPosyanduSchedules(
      items: items,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: 1,
    );
  }
}
