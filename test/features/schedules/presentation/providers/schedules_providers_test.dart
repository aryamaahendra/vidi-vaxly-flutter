import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/features/schedules/presentation/providers/schedules_providers.dart';
import 'package:my_app/features/schedules/data/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/clinical_events_provider.dart';
import 'package:my_app/features/schedules/data/repositories/posyandu_schedules_repository.dart';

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

    test('SchedulesFilterState defaults mySchedules based on authenticated user role', () {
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
        ],
      );
      addTearDown(staffContainer.dispose);

      final staffFilter = staffContainer.read(schedulesFilterProvider);
      expect(staffFilter.mySchedules, isTrue);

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
        ],
      );
      addTearDown(adminContainer.dispose);

      final adminFilter = adminContainer.read(schedulesFilterProvider);
      expect(adminFilter.mySchedules, isFalse);
    });

    test('filter changes reset page to 1', () {
      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionUnauthenticated()),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(schedulesFilterProvider.notifier);

      notifier.setPage(3);
      expect(container.read(schedulesFilterProvider).page, 3);

      notifier.setSearch('Melati');
      expect(container.read(schedulesFilterProvider).page, 1);
      expect(container.read(schedulesFilterProvider).search, 'Melati');

      notifier.setPage(4);
      notifier.setStatus(PosyanduScheduleStatus.today);
      expect(container.read(schedulesFilterProvider).page, 1);
      expect(
        container.read(schedulesFilterProvider).status,
        PosyanduScheduleStatus.today,
      );

      notifier.setPage(2);
      notifier.setFacilityId('fac_1');
      expect(container.read(schedulesFilterProvider).page, 1);
      expect(container.read(schedulesFilterProvider).facilityId, 'fac_1');

      notifier.setPage(3);
      notifier.toggleMySchedules();
      expect(container.read(schedulesFilterProvider).page, 1);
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

        // Initial read
        final initial = await container.read(schedulesListProvider.future);
        expect(initial.items.length, 1);
        expect(fakeRepo.getSchedulesCallCount, 1);

        // Advance clinical epoch
        container.read(clinicalEpochProvider.notifier).notifyMutation();

        // Read again
        final refreshed = await container.read(schedulesListProvider.future);
        expect(refreshed.items.length, 1);
        expect(fakeRepo.getSchedulesCallCount, 2);
      },
    );
  });
}
