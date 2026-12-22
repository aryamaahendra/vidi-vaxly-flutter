import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/features/schedules/presentation/providers/schedules_providers.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/clinical_events_provider.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';

import '../../../../helpers/fake_posyandu_schedules_repository.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Schedules Providers', () {
    late FakePosyanduSchedulesRepository fakeRepo;

    setUp(() {
      fakeRepo = FakePosyanduSchedulesRepository();
    });

    test('schedulesListProvider queries TODAY, UPCOMING, and COMPLETED with pageSize=50 and role-based mySchedules', () async {
      const staffUser = CurrentUser(
        id: 'usr_staff',
        name: 'Staff Worker',
        email: 'staff@example.com',
        role: UserRole.staff,
        status: UserStatus.active,
      );

      final staffContainer = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(staffUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(staffContainer.dispose);

      final staffItems = await staffContainer.read(
        schedulesListProvider.future,
      );
      expect(staffItems.length, 1);
      expect(fakeRepo.recordedQueries.length, 3);
      expect(fakeRepo.recordedQueries.map((q) => q['status']).toSet(), {
        PosyanduScheduleQueryStatus.today,
        PosyanduScheduleQueryStatus.upcoming,
        PosyanduScheduleQueryStatus.completed,
      });
      for (final q in fakeRepo.recordedQueries) {
        expect(q['page'], 1);
        expect(q['pageSize'], 50);
        expect(q['mySchedules'], isTrue);
      }

      const adminUser = CurrentUser(
        id: 'usr_admin',
        name: 'Admin User',
        email: 'admin@example.com',
        role: UserRole.admin,
        status: UserStatus.active,
      );

      final adminContainer = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionAuthenticated(adminUser)),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(adminContainer.dispose);

      await adminContainer.read(schedulesListProvider.future);
      expect(
        fakeRepo.recordedQueries
            .skip(3)
            .every((q) => q['mySchedules'] == false),
        isTrue,
      );
    });

    test(
      'schedulesListProvider refetches when clinicalEpochProvider changes',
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

        final initial = await container.read(schedulesListProvider.future);
        expect(initial.length, 1);
        expect(fakeRepo.getSchedulesCallCount, 3);

        container.read(clinicalEpochProvider.notifier).notifyMutation();

        final refreshed = await container.read(schedulesListProvider.future);
        expect(refreshed.length, 1);
        expect(fakeRepo.getSchedulesCallCount, 6);
      },
    );

    test(
      'scheduleDetailProvider fetches schedule by id and disables auto retry',
      () async {
        final container = ProviderContainer(
          overrides: [
            posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        final detail = await container.read(
          scheduleDetailProvider('sch_fake_1').future,
        );
        expect(fakeRepo.getScheduleCallCount, 1);
        expect(fakeRepo.lastRequestedScheduleId, 'sch_fake_1');
        expect(detail.id, 'sch_fake_1');
        expect(detail.facilityName, 'Posyandu Melati');
      },
    );

    test('scheduleDetailProvider refetches when clinical mutation epoch increments', () async {
      final container = ProviderContainer(
        overrides: [
          posyanduSchedulesRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(scheduleDetailProvider('sch_fake_1').future);
      expect(fakeRepo.getScheduleCallCount, 1);

      container.read(clinicalEpochProvider.notifier).notifyMutation();
      await container.read(scheduleDetailProvider('sch_fake_1').future);
      expect(fakeRepo.getScheduleCallCount, 2);
    });

    test(
      'filterEligibleChildren filters roster client-side by status and search',
      () {
        final defaultChildren =
            FakePosyanduSchedulesRepository.defaultDetail.eligibleChildren;

        var filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.all,
          searchQuery: '',
        );
        expect(filtered.length, 3);

        filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.pending,
          searchQuery: '',
        );
        expect(filtered.length, 1);
        expect(filtered.first.name, 'Ahmad Dahlan');

        filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.partial,
          searchQuery: '',
        );
        expect(filtered.length, 1);
        expect(filtered.first.name, 'Nur Aini');

        filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.served,
          searchQuery: '',
        );
        expect(filtered.length, 1);
        expect(filtered.first.name, 'Bayu Pratama');

        filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.all,
          searchQuery: 'aini',
        );
        expect(filtered.length, 1);
        expect(filtered.first.name, 'Nur Aini');

        filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.all,
          searchQuery: 'MR-003',
        );
        expect(filtered.length, 1);
        expect(filtered.first.name, 'Bayu Pratama');

        filtered = filterEligibleChildren(
          children: defaultChildren,
          statusFilter: EligibleChildrenRosterStatusFilter.pending,
          searchQuery: 'Bayu',
        );
        expect(filtered, isEmpty);
      },
    );
  });
}
