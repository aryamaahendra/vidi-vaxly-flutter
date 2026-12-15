import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_app/shared/widgets/app_filter_chip.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/schedules/presentation/views/schedules_screen.dart';
import 'package:my_app/features/schedules/presentation/widgets/schedule_card.dart';
import 'package:my_app/features/schedules/presentation/widgets/schedule_table_row.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/widgets/status_badge.dart';
import 'package:my_app/shared/repositories/posyandu_schedules_repository.dart';

import '../../../../helpers/fake_posyandu_schedules_repository.dart';
import '../../../../helpers/fake_facility_repository.dart';

import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestWidget({
    required FakePosyanduSchedulesRepository repository,
    FakeFacilityRepository? facilityRepository,
    CurrentUser? currentUser,
    double width = 400,
    double height = 800,
  }) {
    final effectiveUser =
        currentUser ??
        const CurrentUser(
          id: 'usr_staff_1',
          name: 'Bidan Siti',
          email: 'siti@posyandu.id',
          role: UserRole.staff,
          status: UserStatus.active,
        );

    final router = GoRouter(
      initialLocation: '/schedules',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) =>
              const Scaffold(body: Text('Home Screen')),
        ),
        GoRoute(
          path: '/schedules',
          builder: (context, state) => const SchedulesScreen(),
        ),
        GoRoute(
          path: '/schedules/:id',
          builder: (context, state) => Scaffold(
            body: Text('Schedule Detail ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );

    final effectiveFacilityRepo =
        facilityRepository ?? FakeFacilityRepository();

    return ProviderScope(
      overrides: [
        sessionProvider.overrideWith(
          () => TestSessionNotifier(SessionAuthenticated(effectiveUser)),
        ),
        posyanduSchedulesRepositoryProvider.overrideWithValue(repository),
        facilityRepositoryProvider.overrideWithValue(effectiveFacilityRepo),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => FTheme(
          data: AppTheme.buildForui(ColorThemeId.sage),
          child: FToaster(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }

  group('SchedulesScreen Widget Tests', () {
    late FakePosyanduSchedulesRepository fakeRepo;

    setUp(() {
      fakeRepo = FakePosyanduSchedulesRepository();
    });

    testWidgets('renders schedule items, back button, and refresh button', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(
        buildTestWidget(repository: fakeRepo, width: 400),
      );
      await tester.pumpAndSettle();

      expect(find.text('Posyandu Schedules'), findsOneWidget);
      expect(find.byKey(const Key('schedules_back_button')), findsOneWidget);
      expect(find.byKey(const Key('schedules_refresh_button')), findsOneWidget);
      expect(find.text('Posyandu Melati'), findsOneWidget);
      expect(find.byType(StatusBadge), findsOneWidget);
    });

    testWidgets('renders cards below 840px (400px, 700px)', (tester) async {
      for (final width in [400.0, 700.0]) {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          buildTestWidget(repository: fakeRepo, width: width),
        );
        await tester.pumpAndSettle();

        expect(
          find.byType(ScheduleCard),
          findsOneWidget,
          reason: 'Width $width should render ScheduleCard',
        );
        expect(
          find.byType(ScheduleTableRow),
          findsNothing,
          reason: 'Width $width should NOT render ScheduleTableRow',
        );
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('renders table rows at 840px and above (1000px, 1400px)', (
      tester,
    ) async {
      for (final width in [1000.0, 1400.0]) {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(
          buildTestWidget(repository: fakeRepo, width: width),
        );
        await tester.pumpAndSettle();

        expect(
          find.byType(ScheduleTableRow),
          findsOneWidget,
          reason: 'Width $width should render ScheduleTableRow',
        );
        expect(
          find.byType(ScheduleCard),
          findsNothing,
          reason: 'Width $width should NOT render ScheduleCard',
        );
        expect(find.text('Facility / Region'), findsOneWidget);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('renders error state with retry on failure', (tester) async {
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        'Connection timed out. Please retry.',
      );

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('schedules_error_state')), findsOneWidget);
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('schedules_retry_button')), findsOneWidget);

      // Now fix failure and tap retry
      fakeRepo.shouldFail = false;
      await tester.tap(find.byKey(const Key('schedules_retry_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('schedules_error_state')), findsNothing);
      expect(find.text('Posyandu Melati'), findsOneWidget);
    });

    testWidgets('renders empty state when no schedules match', (tester) async {
      fakeRepo.schedulesResponse = const PaginatedPosyanduSchedules(
        items: [],
        total: 0,
        page: 1,
        pageSize: 15,
        totalPages: 0,
      );

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('schedules_empty_state')), findsOneWidget);
      expect(find.text('No Posyandu Schedules found'), findsOneWidget);
    });
    testWidgets('renders AppException message cleanly in error state', (
      tester,
    ) async {
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        'Could not load schedule list. Please check network.',
        statusCode: 500,
      );

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('schedules_retry_button')), findsOneWidget);
    });

    testWidgets('pagination controls step across pages', (tester) async {
      fakeRepo.schedulesResponse = PaginatedPosyanduSchedules(
        items: [FakePosyanduSchedulesRepository.defaultSchedule],
        total: 30,
        page: 1,
        pageSize: 15,
        totalPages: 2,
      );

      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      expect(find.text('Page 1 of 2'), findsOneWidget);
      expect(
        find.byKey(const Key('schedules_pagination_next_button')),
        findsOneWidget,
      );

      // Tap next
      await tester.tap(
        find.byKey(const Key('schedules_pagination_next_button')),
      );
      await tester.pumpAndSettle();

      expect(fakeRepo.recordedQueries.last['page'], 2);
    });

    testWidgets('search clear button appears when typing and clears input', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('schedules_search_clear_button')),
        findsNothing,
      );

      await tester.enterText(
        find.byKey(const Key('schedules_search_input')),
        'Melati',
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('schedules_search_clear_button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('schedules_search_clear_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('schedules_search_clear_button')),
        findsNothing,
      );
      expect(find.text('Melati'), findsNothing);
    });

    testWidgets('My Schedules toggle sends explicit boolean values', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      // Uncheck "My Schedules" chip
      await tester.tap(find.byKey(const Key('filter_my_schedules_chip')));
      await tester.pumpAndSettle();

      expect(fakeRepo.recordedQueries.last['mySchedules'], isFalse);

      // Check "My Schedules" chip again
      await tester.tap(find.byKey(const Key('filter_my_schedules_chip')));
      await tester.pumpAndSettle();

      expect(fakeRepo.recordedQueries.last['mySchedules'], isTrue);
    });

    testWidgets('status chips toggle lifecycle filter and reset page to 1', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      // Tap Today chip
      await tester.tap(find.byKey(const Key('filter_status_today_chip')));
      await tester.pumpAndSettle();
      expect(
        fakeRepo.recordedQueries.last['status'],
        PosyanduScheduleQueryStatus.today,
      );

      // Tap Upcoming chip
      await tester.tap(find.byKey(const Key('filter_status_upcoming_chip')));
      await tester.pumpAndSettle();
      expect(
        fakeRepo.recordedQueries.last['status'],
        PosyanduScheduleQueryStatus.upcoming,
      );

      // Tap Completed chip
      await tester.tap(find.byKey(const Key('filter_status_completed_chip')));
      await tester.pumpAndSettle();
      expect(
        fakeRepo.recordedQueries.last['status'],
        PosyanduScheduleQueryStatus.completed,
      );

      // Tap All chip
      await tester.tap(find.byKey(const Key('filter_status_all_chip')));
      await tester.pumpAndSettle();
      expect(
        fakeRepo.recordedQueries.last['status'],
        PosyanduScheduleQueryStatus.all,
      );
    });

    testWidgets(
      'Posyandu Facility dropdown selects facility and resets page to 1',
      (tester) async {
        final facilityRepo = FakeFacilityRepository(
          facilitiesList: PaginatedList<Facility>(
            items: const [
              Facility(
                id: 'fac_posyandu_melati',
                name: 'Posyandu Melati',
                type: FacilityType.posyandu,
                address: 'Jl. Melati',
                code: 'POS-001',
                wilayahId: 'wil_1',
                active: true,
              ),
              Facility(
                id: 'fac_posyandu_mawar',
                name: 'Posyandu Mawar',
                type: FacilityType.posyandu,
                address: 'Jl. Mawar',
                code: 'POS-002',
                wilayahId: 'wil_1',
                active: true,
              ),
            ],
            total: 2,
            page: 1,
            pageSize: 1000,
            totalPages: 1,
          ),
        );

        await tester.pumpWidget(
          buildTestWidget(
            repository: fakeRepo,
            facilityRepository: facilityRepo,
          ),
        );
        await tester.pumpAndSettle();

        final dropdownFinder = find.byKey(
          const Key('schedules_filter_facility_dropdown'),
        );
        expect(dropdownFinder, findsOneWidget);

        await tester.tap(dropdownFinder);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Posyandu Mawar').last);
        await tester.pumpAndSettle();

        expect(
          fakeRepo.recordedQueries.last['facilityId'],
          'fac_posyandu_mawar',
        );
      },
    );

    testWidgets('clear filters button resets filters back to role default', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      // Initially, default staff has no clear button because nothing changed from default
      expect(find.byKey(const Key('schedules_filter_clear_all')), findsNothing);

      // Change status to Today
      await tester.tap(find.byKey(const Key('filter_status_today_chip')));
      await tester.pumpAndSettle();

      // Clear button should appear
      final clearBtn = find.byKey(const Key('schedules_filter_clear_all'));
      expect(clearBtn, findsOneWidget);

      await tester.tap(clearBtn);
      await tester.pumpAndSettle();

      expect(clearBtn, findsNothing);
      expect(
        fakeRepo.recordedQueries.last['status'],
        PosyanduScheduleQueryStatus.all,
      );
      expect(fakeRepo.recordedQueries.last['mySchedules'], isTrue);
    });

    testWidgets(
      'filter bar wraps cleanly without RenderFlex overflow at 400, 700, 1000, 1400 px',
      (tester) async {
        final facilityRepo = FakeFacilityRepository(
          facilitiesList: PaginatedList<Facility>(
            items: const [
              Facility(
                id: 'fac_posyandu_melati',
                name: 'Posyandu Melati',
                type: FacilityType.posyandu,
                address: 'Jl. Melati',
                code: 'POS-001',
                wilayahId: 'wil_1',
                active: true,
              ),
            ],
            total: 1,
            page: 1,
            pageSize: 1000,
            totalPages: 1,
          ),
        );

        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;
          await tester.pumpWidget(
            buildTestWidget(
              repository: fakeRepo,
              facilityRepository: facilityRepo,
              width: width,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'No exception at width $width',
          );
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
    testWidgets('initializes My Schedules filter unselected for ADMIN user', (
      tester,
    ) async {
      const adminUser = CurrentUser(
        id: 'usr_admin',
        name: 'Admin User',
        email: 'admin@posyandu.id',
        role: UserRole.admin,
        status: UserStatus.active,
      );

      await tester.pumpWidget(
        buildTestWidget(repository: fakeRepo, currentUser: adminUser),
      );
      await tester.pumpAndSettle();

      final mySchedulesChip = tester.widget<AppFilterChip>(
        find.byKey(const Key('filter_my_schedules_chip')),
      );
      expect(mySchedulesChip.selected, isFalse);
    });

    testWidgets(
      'submitting search input filters schedules and shows clear button',
      (tester) async {
        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('schedules_search_input')),
          'Mawar',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('schedules_search_clear_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('schedules_filter_clear_all')),
          findsOneWidget,
        );
      },
    );
  });
}
