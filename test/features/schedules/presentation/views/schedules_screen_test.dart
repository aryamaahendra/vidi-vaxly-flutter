import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/schedules/presentation/views/schedules_screen.dart';
import 'package:my_app/features/schedules/presentation/widgets/schedule_card.dart';
import 'package:my_app/features/schedules/presentation/widgets/schedule_table_row.dart';
import 'package:my_app/features/schedules/data/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/widgets/status_badge.dart';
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

  Widget buildTestWidget({
    required FakePosyanduSchedulesRepository repository,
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

    return ProviderScope(
      overrides: [
        sessionProvider.overrideWith(
          () => TestSessionNotifier(SessionAuthenticated(effectiveUser)),
        ),
        posyanduSchedulesRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        routerConfig: router,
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
        expect(find.text('Facility / Wilayah'), findsOneWidget);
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
      expect(find.text('Connection timed out. Please retry.'), findsOneWidget);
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
        find.text('Could not load schedule list. Please check network.'),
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
  });
}
