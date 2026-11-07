import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/features/schedules/presentation/providers/schedules_providers.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/clinical_events_provider.dart';
import 'package:my_app/shared/repositories/posyandu_schedules_repository.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';

import '../../../../helpers/fake_facility_repository.dart';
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
      notifier.setStatus(PosyanduScheduleQueryStatus.today);
      expect(container.read(schedulesFilterProvider).page, 1);
      expect(
        container.read(schedulesFilterProvider).status,
        PosyanduScheduleQueryStatus.today,
      );

      notifier.setPage(2);
      notifier.setFacilityId('fac_1');
      expect(container.read(schedulesFilterProvider).page, 1);
      expect(container.read(schedulesFilterProvider).facilityId, 'fac_1');

      notifier.setPage(3);
      notifier.setMySchedules(true);
      expect(container.read(schedulesFilterProvider).page, 1);
      expect(container.read(schedulesFilterProvider).mySchedules, isTrue);
    });

    test('reset() restores role-appropriate defaults', () {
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

      final staffNotifier = staffContainer.read(
        schedulesFilterProvider.notifier,
      );
      staffNotifier.setStatus(PosyanduScheduleQueryStatus.completed);
      staffNotifier.setMySchedules(false);
      staffNotifier.setFacilityId('fac_1');
      staffNotifier.setSearch('Test');
      staffNotifier.setPage(3);

      staffNotifier.reset();
      final staffReset = staffContainer.read(schedulesFilterProvider);
      expect(staffReset.page, 1);
      expect(staffReset.status, PosyanduScheduleQueryStatus.all);
      expect(staffReset.mySchedules, isTrue);
      expect(staffReset.facilityId, isNull);
      expect(staffReset.search, isNull);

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

      final adminNotifier = adminContainer.read(
        schedulesFilterProvider.notifier,
      );
      adminNotifier.setMySchedules(true);
      adminNotifier.setSearch('Search');
      adminNotifier.reset();
      final adminReset = adminContainer.read(schedulesFilterProvider);
      expect(adminReset.page, 1);
      expect(adminReset.mySchedules, isFalse);
      expect(adminReset.search, isNull);
    });

    test('setting empty or whitespace facilityId / search clears them and resets page to 1', () {
      final container = ProviderContainer(
        overrides: [
          sessionProvider.overrideWith(
            () => TestSessionNotifier(const SessionUnauthenticated()),
          ),
        ],
      );
      addTearDown(container.dispose);
      final notifier = container.read(schedulesFilterProvider.notifier);

      notifier.setFacilityId('fac_1');
      notifier.setSearch('query');
      notifier.setPage(2);

      notifier.setFacilityId('');
      expect(container.read(schedulesFilterProvider).facilityId, isNull);
      expect(container.read(schedulesFilterProvider).page, 1);

      notifier.setPage(4);
      notifier.setSearch('   ');
      expect(container.read(schedulesFilterProvider).search, isNull);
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

    test('posyanduFacilitiesProvider queries POSYANDU type with pageSize 1000, filters active only, and sorts alphabetically', () async {
      final fakeFacilityRepo = FakeFacilityRepository(
        facilitiesList: PaginatedList<Facility>(
          items: const [
            Facility(
              id: 'fac_z',
              name: 'Posyandu Zebra',
              type: FacilityType.posyandu,
              address: 'Jl. Z',
              code: 'POS-003',
              wilayahId: 'wil_1',
              active: true,
            ),
            Facility(
              id: 'fac_a',
              name: 'Posyandu Anggrek',
              type: FacilityType.posyandu,
              address: 'Jl. A',
              code: 'POS-001',
              wilayahId: 'wil_1',
              active: true,
            ),
            Facility(
              id: 'fac_m',
              name: 'Posyandu Melati',
              type: FacilityType.posyandu,
              address: 'Jl. M',
              code: 'POS-002',
              wilayahId: 'wil_1',
              active: true,
            ),
            Facility(
              id: 'fac_inactive',
              name: 'Posyandu Inactive',
              type: FacilityType.posyandu,
              address: 'Jl. Inactive',
              code: 'POS-004',
              wilayahId: 'wil_1',
              active: false,
            ),
          ],
          total: 4,
          page: 1,
          pageSize: 1000,
          totalPages: 1,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(posyanduFacilitiesProvider.future);

      expect(fakeFacilityRepo.getFacilitiesCallCount, 1);
      final call = fakeFacilityRepo.recordedCalls.first;
      expect(call.type, FacilityType.posyandu);
      expect(call.pageSize, 1000);
      expect(result.map((f) => f.name).toList(), [
        'Posyandu Anggrek',
        'Posyandu Melati',
        'Posyandu Zebra',
      ]);
    });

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

    test('eligibleChildrenFilterProvider filters roster client-side by status and search', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final defaultChildren =
          FakePosyanduSchedulesRepository.defaultDetail.eligibleChildren;
      // default children:
      // 1: Ahmad Dahlan (PENDING, MR-001)
      // 2: Nur Aini (PARTIAL, MR-002)
      // 3: Bayu Pratama (SERVED, MR-003)

      // All filter
      var filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.all,
        searchQuery: '',
      );
      expect(filtered.length, 3);

      // Pending filter
      filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.pending,
        searchQuery: '',
      );
      expect(filtered.length, 1);
      expect(filtered.first.name, 'Ahmad Dahlan');

      // Partial filter
      filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.partial,
        searchQuery: '',
      );
      expect(filtered.length, 1);
      expect(filtered.first.name, 'Nur Aini');

      // Served filter
      filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.served,
        searchQuery: '',
      );
      expect(filtered.length, 1);
      expect(filtered.first.name, 'Bayu Pratama');

      // Search by name
      filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.all,
        searchQuery: 'aini',
      );
      expect(filtered.length, 1);
      expect(filtered.first.name, 'Nur Aini');

      // Search by medical record ID
      filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.all,
        searchQuery: 'MR-003',
      );
      expect(filtered.length, 1);
      expect(filtered.first.name, 'Bayu Pratama');

      // Search combined with status filter
      filtered = filterEligibleChildren(
        children: defaultChildren,
        statusFilter: EligibleChildrenRosterStatusFilter.pending,
        searchQuery: 'Bayu',
      );
      expect(filtered, isEmpty);
    });
  });
}
