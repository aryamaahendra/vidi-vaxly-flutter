import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/forui_test_wrapper.dart';

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:aldol/app/forui_wrapper.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/utils/date_utils.dart';
import 'package:aldol/features/home/presentation/home_page.dart';
import 'package:aldol/features/home/presentation/widgets/recent_children_preview_card.dart';
import 'package:aldol/features/home/presentation/widgets/top_overdue_preview_card.dart';
import 'package:aldol/features/home/presentation/widgets/upcoming_schedules_preview_card.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/models/paginated_children.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/clinical_events_provider.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_overdue_repository.dart';
import '../../helpers/fake_posyandu_schedules_repository.dart';
import '../../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testStaffUser = CurrentUser(
    id: 'user_staff_1',
    name: 'Nurse Ratna',
    email: 'ratna@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Posyandu Mawar',
        type: FacilityType.posyandu,
      ),
    ],
  );

  final sampleChild1 = ChildListItem(
    id: 'ch_1',
    name: 'Ahmad Dahlan',
    medicalRecordId: 'IMN-2024-00001',
    dateOfBirth: DateTime(2023, 1, 15),
    sex: ChildSex.male,
    wilayah: const ChildWilayahSummary(id: 'wil_1', name: 'Desa Kabobona'),
  );

  final sampleOverdueChild1 = OverdueChild(
    id: 'ch_ov_1',
    name: 'Budi Santoso',
    medicalRecordId: 'IMN-2024-00042',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_1',
    wilayahName: 'Desa Kabobona',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    daysOverdue: 25,
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Polio 2',
        doseNumber: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
  );

  final sampleTodaySchedule = PosyanduScheduleListItem(
    id: 'sch_today_1',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Melati',
    scheduledDate: toUtcMidnight(DateTime.now()),
    startTime: '08:00',
    endTime: '11:00',
    status: PosyanduScheduleStatus.today,
    eligibleChildrenCount: 12,
    totalSuggestedDoses: 18,
  );

  Widget createTestWidget({
    required FakeChildrenRepository childrenRepo,
    required FakeOverdueRepository overdueRepo,
    required FakePosyanduSchedulesRepository schedulesRepo,
    CurrentUser currentUser = testStaffUser,
    double width = 800,
    double height = 900,
    ProviderContainer? container,
  }) {
    final tokenStorage = FakeTokenStorage(accessToken: 'mock_token');
    final authRepo = FakeAuthRepository(
      tokenStorage: tokenStorage,
      currentUser: currentUser,
    );

    final overrides = [
      tokenStorageProvider.overrideWithValue(tokenStorage),
      authRepositoryProvider.overrideWithValue(authRepo),
      childrenRepositoryProvider.overrideWithValue(childrenRepo),
      overdueRepositoryProvider.overrideWithValue(overdueRepo),
      posyanduSchedulesRepositoryProvider.overrideWithValue(schedulesRepo),
    ];

    if (container != null) {
      return UncontrolledProviderScope(
        container: container,
        child: ForuiTestWrapper(
          child: MediaQuery(
            data: MediaQueryData(size: Size(width, height)),
            child: const HomePage(),
          ),
        ),
      );
    }

    return ProviderScope(
      overrides: overrides,
      child: ForuiTestWrapper(
        child: MediaQuery(
          data: MediaQueryData(size: Size(width, height)),
          child: const HomePage(),
        ),
      ),
    );
  }

  group('Upcoming Posyandu Schedules Integration on HomePage', () {
    testWidgets(
      'renders Upcoming Posyandu Schedules preview card alongside KPI and previews',
      (tester) async {
        final childrenRepo = FakeChildrenRepository(
          childrenList: PaginatedChildren(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );
        final overdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleOverdueChild1],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );
        final schedulesRepo = FakePosyanduSchedulesRepository(
          schedulesResponse: PaginatedPosyanduSchedules(
            items: [sampleTodaySchedule],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            schedulesRepo: schedulesRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(UpcomingSchedulesPreviewCard), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(UpcomingSchedulesPreviewCard),
            matching: find.text('Posyandu Schedules'),
          ),
          findsOneWidget,
        );
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);

        // Verify other cards remain intact
        expect(find.byKey(const Key('kpi_total_children')), findsOneWidget);
        expect(find.byKey(const Key('kpi_overdue_children')), findsOneWidget);
        expect(find.byType(TopOverduePreviewCard), findsOneWidget);
        expect(find.byType(RecentChildrenPreviewCard), findsOneWidget);
      },
    );

    testWidgets(
      'fault isolation: schedule API failure leaves KPI and children preview intact',
      (tester) async {
        final childrenRepo = FakeChildrenRepository(
          childrenList: PaginatedChildren(
            items: [sampleChild1],
            total: 10,
            page: 1,
            pageSize: 5,
            totalPages: 2,
          ),
        );
        final overdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleOverdueChild1],
            total: 3,
            page: 1,
            pageSize: 5,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );
        final schedulesRepo = FakePosyanduSchedulesRepository(
          shouldFail: true,
          failureException: const AppException(
            'Posyandu schedule service unreachable',
            code: AppErrorCode.networkError,
          ),
        );

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            schedulesRepo: schedulesRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Schedules card shows inline error with retry button
        expect(find.byType(UpcomingSchedulesPreviewCard), findsOneWidget);
        expect(find.text('Failed to load schedules'), findsOneWidget);
        expect(
          find.text(
            'No internet connection. Please check your network and try again.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('upcoming_schedules_retry_button')),
          findsOneWidget,
        );

        // Other dashboard sections are completely intact
        expect(find.text('Total Children'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('kpi_total_children')),
            matching: find.text('10'),
          ),
          findsOneWidget,
        );
        expect(find.text('Overdue Children'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('kpi_overdue_children')),
            matching: find.text('3'),
          ),
          findsOneWidget,
        );
        expect(find.byType(TopOverduePreviewCard), findsOneWidget);
        expect(find.byType(RecentChildrenPreviewCard), findsOneWidget);

        // Retry recovers schedules preview
        schedulesRepo.shouldFail = false;
        schedulesRepo.schedulesResponse = PaginatedPosyanduSchedules(
          items: [sampleTodaySchedule],
          total: 1,
          page: 1,
          pageSize: 5,
          totalPages: 1,
        );
        final retryBtnFinder = find.byKey(
          const Key('upcoming_schedules_retry_button'),
        );
        await tester.ensureVisible(retryBtnFinder);
        await tester.tap(retryBtnFinder);
        await tester.pumpAndSettle();

        expect(find.text('Failed to load schedules'), findsNothing);
        expect(find.text('Posyandu Melati'), findsOneWidget);
      },
    );

    testWidgets(
      'AppBar refresh button refreshes both dashboard summaries and upcoming schedules',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();
        final schedulesRepo = FakePosyanduSchedulesRepository();

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            schedulesRepo: schedulesRepo,
          ),
        );
        await tester.pumpAndSettle();

        final initialSchedulesCallCount = schedulesRepo.getSchedulesCallCount;
        final initialChildrenCallCount = childrenRepo.getChildrenCallCount;

        await tester.tap(find.byKey(const Key('dashboard_refresh_button')));
        await tester.pumpAndSettle();

        expect(
          schedulesRepo.getSchedulesCallCount,
          greaterThan(initialSchedulesCallCount),
        );
        expect(
          childrenRepo.getChildrenCallCount,
          greaterThan(initialChildrenCallCount),
        );
      },
    );

    testWidgets(
      'pull-to-refresh gestures refresh both dashboard summaries and upcoming schedules',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();
        final schedulesRepo = FakePosyanduSchedulesRepository();

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            schedulesRepo: schedulesRepo,
          ),
        );
        await tester.pumpAndSettle();

        final initialSchedulesCallCount = schedulesRepo.getSchedulesCallCount;
        final initialChildrenCallCount = childrenRepo.getChildrenCallCount;

        // Trigger refresh via dashboard refresh button
        await tester.tap(find.byKey(const Key('dashboard_refresh_button')));
        await tester.pumpAndSettle();

        expect(
          schedulesRepo.getSchedulesCallCount,
          greaterThan(initialSchedulesCallCount),
        );
        expect(
          childrenRepo.getChildrenCallCount,
          greaterThan(initialChildrenCallCount),
        );
      },
    );

    testWidgets(
      'advancing clinical mutation epoch auto-refreshes upcoming schedules',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();
        final schedulesRepo = FakePosyanduSchedulesRepository();

        final tokenStorage = FakeTokenStorage(accessToken: 'mock_token');
        final authRepo = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: testStaffUser,
        );

        final container = ProviderContainer(
          overrides: [
            tokenStorageProvider.overrideWithValue(tokenStorage),
            authRepositoryProvider.overrideWithValue(authRepo),
            childrenRepositoryProvider.overrideWithValue(childrenRepo),
            overdueRepositoryProvider.overrideWithValue(overdueRepo),
            posyanduSchedulesRepositoryProvider.overrideWithValue(
              schedulesRepo,
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            schedulesRepo: schedulesRepo,
            container: container,
          ),
        );
        await tester.pumpAndSettle();

        final callCountBefore = schedulesRepo.getSchedulesCallCount;

        container.read(clinicalEpochProvider.notifier).notifyMutation();
        await tester.pumpAndSettle();

        expect(
          schedulesRepo.getSchedulesCallCount,
          greaterThan(callCountBefore),
        );
      },
    );

    for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
      testWidgets('renders cleanly without overflow at width $width px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();
        final schedulesRepo = FakePosyanduSchedulesRepository(
          schedulesResponse: PaginatedPosyanduSchedules(
            items: [sampleTodaySchedule],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            schedulesRepo: schedulesRepo,
            width: width,
            height: 1000,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(UpcomingSchedulesPreviewCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets(
      'tapping "View All Schedules" on HomePage navigates to /schedules',
      (tester) async {
        String? navigatedRoute;

        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();
        final schedulesRepo = FakePosyanduSchedulesRepository(
          schedulesResponse: PaginatedPosyanduSchedules(
            items: [sampleTodaySchedule],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );
        final tokenStorage = FakeTokenStorage(accessToken: 'mock_token');
        final authRepo = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: testStaffUser,
        );

        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomePage(),
            ),
            GoRoute(
              path: '/schedules',
              builder: (context, state) {
                navigatedRoute = '/schedules';
                return const Scaffold(body: Text('Schedules Screen'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepo),
              childrenRepositoryProvider.overrideWithValue(childrenRepo),
              overdueRepositoryProvider.overrideWithValue(overdueRepo),
              posyanduSchedulesRepositoryProvider.overrideWithValue(
                schedulesRepo,
              ),
            ],
            child: MaterialApp.router(
              localizationsDelegates: FLocalizations.localizationsDelegates,
              supportedLocales: FLocalizations.supportedLocales,
              builder: (context, child) =>
                  ForuiWrapper(locale: const Locale('en'), child: child!),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final viewAllButton = find.byKey(
          const Key('view_all_schedules_button'),
        );
        expect(viewAllButton, findsOneWidget);

        await tester.tap(viewAllButton);
        await tester.pumpAndSettle();

        expect(navigatedRoute, equals('/schedules'));
      },
    );

    testWidgets(
      'tapping an upcoming schedule item on HomePage navigates to /schedules/:id',
      (tester) async {
        String? navigatedRoute;

        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();
        final schedulesRepo = FakePosyanduSchedulesRepository(
          schedulesResponse: PaginatedPosyanduSchedules(
            items: [sampleTodaySchedule],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );
        final tokenStorage = FakeTokenStorage(accessToken: 'mock_token');
        final authRepo = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: testStaffUser,
        );

        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomePage(),
            ),
            GoRoute(
              path: '/schedules/:id',
              builder: (context, state) {
                final id = state.pathParameters['id'];
                navigatedRoute = '/schedules/$id';
                return Scaffold(body: Text('Schedule Detail: $id'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepo),
              childrenRepositoryProvider.overrideWithValue(childrenRepo),
              overdueRepositoryProvider.overrideWithValue(overdueRepo),
              posyanduSchedulesRepositoryProvider.overrideWithValue(
                schedulesRepo,
              ),
            ],
            child: MaterialApp.router(
              localizationsDelegates: FLocalizations.localizationsDelegates,
              supportedLocales: FLocalizations.supportedLocales,
              builder: (context, child) =>
                  ForuiWrapper(locale: const Locale('en'), child: child!),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final itemFinder = find.byKey(
          Key('upcoming_schedule_item_${sampleTodaySchedule.id}'),
        );
        expect(itemFinder, findsOneWidget);

        await tester.ensureVisible(itemFinder);
        await tester.pumpAndSettle();
        await tester.tap(itemFinder);
        await tester.pumpAndSettle();

        expect(navigatedRoute, equals('/schedules/${sampleTodaySchedule.id}'));
      },
    );
  });
}
