import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/features/schedules/presentation/views/schedules_screen.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';
import 'package:aldol/shared/widgets/app_choice_chip.dart';
import 'package:aldol/shared/widgets/app_filter_chip.dart';
import 'package:aldol/shared/widgets/schedule_agenda_card.dart';
import 'package:aldol/shared/widgets/schedule_line_calendar.dart';
import 'package:aldol/shared/widgets/status_badge.dart';

import '../../../../helpers/fake_posyandu_schedules_repository.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final referenceToday = DateTime.utc(2026, 11, 6);

  Widget buildTestWidget({
    required FakePosyanduSchedulesRepository repository,
    CurrentUser? currentUser,
    DateTime? today,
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
          builder: (context, state) =>
              SchedulesScreen(today: today ?? referenceToday),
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

    testWidgets(
      'renders header, line calendar, month caption, and active-day agenda cards without filters',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        expect(find.text('Posyandu Schedules'), findsOneWidget);
        expect(find.byKey(const Key('schedules_back_button')), findsOneWidget);
        expect(
          find.byKey(const Key('schedules_refresh_button')),
          findsOneWidget,
        );
        expect(find.byType(ScheduleLineCalendar), findsOneWidget);
        expect(find.text('November 2026'), findsOneWidget);
        expect(find.byType(ScheduleAgendaCard), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.byType(StatusBadge), findsOneWidget);

        // Filters and search are removed.
        expect(find.byType(FTextField), findsNothing);
        expect(find.byType(AppFilterChip), findsNothing);
        expect(find.byType(AppChoiceChip), findsNothing);
      },
    );

    testWidgets(
      'supports -14 to +14 day range, switching between past, today, and future schedules',
      (tester) async {
        fakeRepo.schedulesResponse = PaginatedPosyanduSchedules(
          items: [
            PosyanduScheduleListItem(
              id: 'sch_past',
              facilityId: 'fac_past',
              facilityName: 'Posyandu Kemarin',
              scheduledDate: referenceToday.subtract(const Duration(days: 1)),
              startTime: '08:00',
              status: PosyanduScheduleStatus.completed,
            ),
            PosyanduScheduleListItem(
              id: 'sch_today',
              facilityId: 'fac_today',
              facilityName: 'Posyandu Melati',
              scheduledDate: referenceToday,
              startTime: '08:30',
              status: PosyanduScheduleStatus.today,
            ),
            PosyanduScheduleListItem(
              id: 'sch_future',
              facilityId: 'fac_future',
              facilityName: 'Posyandu Mawar',
              scheduledDate: referenceToday.add(const Duration(days: 1)),
              startTime: '09:00',
              status: PosyanduScheduleStatus.upcoming,
            ),
          ],
          total: 3,
          page: 1,
          pageSize: 100,
          totalPages: 1,
        );

        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        // Today (6 Nov) is active by default, and -14 (23 Oct) and +14 (20 Nov) exist in the strip.
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Posyandu Kemarin'), findsNothing);
        expect(find.text('Posyandu Mawar'), findsNothing);
        expect(
          find.byKey(const Key('schedules_day_tile_2026_10_23')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('schedules_day_tile_2026_11_20')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('schedules_day_tile_2026_10_22')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('schedules_day_tile_2026_11_21')),
          findsNothing,
        );

        // Tap yesterday (5 Nov) -> shows past schedule.
        await tester.tap(find.byKey(const Key('schedules_day_tile_2026_11_5')));
        await tester.pumpAndSettle();
        expect(find.text('Posyandu Kemarin'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsNothing);

        // Tap tomorrow (7 Nov) -> shows future schedule.
        await tester.tap(find.byKey(const Key('schedules_day_tile_2026_11_7')));
        await tester.pumpAndSettle();
        expect(find.text('Posyandu Mawar'), findsOneWidget);
        expect(find.text('Posyandu Kemarin'), findsNothing);
      },
    );

    testWidgets(
      'shows empty-day card with jump button and jumps to next scheduled day',
      (tester) async {
        fakeRepo.schedulesResponse = PaginatedPosyanduSchedules(
          items: [
            PosyanduScheduleListItem(
              id: 'sch_future',
              facilityId: 'fac_future',
              facilityName: 'Posyandu Mawar',
              scheduledDate: referenceToday.add(const Duration(days: 2)),
              startTime: '09:00',
              status: PosyanduScheduleStatus.upcoming,
            ),
          ],
          total: 1,
          page: 1,
          pageSize: 100,
          totalPages: 1,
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
          find.byKey(const Key('schedules_empty_day_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('schedules_jump_next_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('schedules_jump_next_button')));
        await tester.pumpAndSettle();

        expect(find.text('Posyandu Mawar'), findsOneWidget);
      },
    );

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

      fakeRepo.shouldFail = false;
      await tester.tap(find.byKey(const Key('schedules_retry_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('schedules_error_state')), findsNothing);
      expect(find.text('Posyandu Melati'), findsOneWidget);
    });

    testWidgets('renders empty state when no schedules exist', (tester) async {
      fakeRepo.schedulesResponse = const PaginatedPosyanduSchedules(
        items: [],
        total: 0,
        page: 1,
        pageSize: 100,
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

    testWidgets('tapping an agenda card opens schedule detail route', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ScheduleAgendaCard).first);
      await tester.pumpAndSettle();

      expect(find.text('Schedule Detail sch_fake_1'), findsOneWidget);
    });

    testWidgets(
      'renders cleanly without overflow at 400, 700, 1000, and 1400 px',
      (tester) async {
        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'No exception at width $width',
          );
          expect(find.byType(ScheduleLineCalendar), findsOneWidget);
          expect(find.byType(ScheduleAgendaCard), findsOneWidget);
        }
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
  });
}
