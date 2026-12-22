import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/app.dart';
import 'package:forui/forui.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/utils/date_utils.dart';
import 'package:aldol/features/home/presentation/widgets/dashboard_quick_actions.dart';
import 'package:aldol/features/schedules/presentation/views/schedules_screen.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';
import 'package:aldol/shared/widgets/schedule_agenda_card.dart';
import 'package:aldol/shared/widgets/schedule_line_calendar.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_overdue_repository.dart';
import '../../helpers/fake_posyandu_schedules_repository.dart';
import '../../helpers/fake_locale_storage.dart';
import '../../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  FakePosyanduSchedulesRepository buildTodayRepo() {
    final today = toUtcMidnight(DateTime.now());
    return FakePosyanduSchedulesRepository(
      schedulesResponse: PaginatedPosyanduSchedules(
        items: [
          PosyanduScheduleListItem(
            id: 'sch_fake_1',
            facilityId: 'fac_1',
            facilityName: 'Posyandu Melati',
            scheduledDate: today,
            startTime: '08:00',
            endTime: '11:00',
            status: PosyanduScheduleStatus.today,
            wilayahId: 'wil_1',
            wilayahName: 'Desa Kabobona',
            eligibleChildrenCount: 12,
            servedChildrenCount: 5,
            totalSuggestedDoses: 18,
          ),
        ],
        total: 1,
        page: 1,
        pageSize: 100,
        totalPages: 1,
      ),
    );
  }

  group('Posyandu Schedules Navigation & Multi-Viewport Suite (400, 700, 1000, 1400 px)', () {
    Future<void> pumpAppAtWidth(
      WidgetTester tester, {
      required double width,
      required FakePosyanduSchedulesRepository schedulesRepo,
    }) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tokenStorage = FakeTokenStorage(accessToken: 'token');
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            authRepositoryProvider.overrideWithValue(authRepository),
            childrenRepositoryProvider.overrideWithValue(
              FakeChildrenRepository(),
            ),
            overdueRepositoryProvider.overrideWithValue(
              FakeOverdueRepository(),
            ),
            posyanduSchedulesRepositoryProvider.overrideWithValue(
              schedulesRepo,
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'Quick action navigates to /schedules, preserves shell nav, and back returns to /home',
      (tester) async {
        final fakeRepo = buildTodayRepo();
        await pumpAppAtWidth(tester, width: 400, schedulesRepo: fakeRepo);

        expect(find.byType(DashboardQuickActions), findsOneWidget);
        expect(find.byKey(const Key('quick_action_schedules')), findsOneWidget);

        await tester.tap(find.byKey(const Key('quick_action_schedules')));
        await tester.pumpAndSettle();

        expect(find.byType(SchedulesScreen), findsOneWidget);
        expect(find.text('Posyandu Schedules'), findsOneWidget);
        expect(find.byKey(const Key('compact_floating_dock')), findsOneWidget);

        await tester.tap(find.byKey(const Key('schedules_back_button')));
        await tester.pumpAndSettle();

        expect(find.byType(DashboardQuickActions), findsOneWidget);
      },
    );

    testWidgets(
      'Renders line calendar and agenda cards cleanly at 400, 700, 1000, and 1400 px',
      (tester) async {
        final fakeRepo = buildTodayRepo();

        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          await pumpAppAtWidth(tester, width: width, schedulesRepo: fakeRepo);

          await tester.tap(find.byKey(const Key('quick_action_schedules')));
          await tester.pumpAndSettle();

          expect(find.byType(SchedulesScreen), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(SchedulesScreen),
              matching: find.byType(ScheduleLineCalendar),
            ),
            findsOneWidget,
            reason: 'At width $width, ScheduleLineCalendar should render',
          );
          expect(
            find.descendant(
              of: find.byType(SchedulesScreen),
              matching: find.byType(ScheduleAgendaCard),
            ),
            findsOneWidget,
            reason: 'At width $width, ScheduleAgendaCard should render',
          );

          await tester.tap(find.byKey(const Key('schedules_back_button')));
          await tester.pumpAndSettle();
        }
      },
    );

    testWidgets(
      'SchedulesScreen uses Forui widgets (no Material UI) and navigates to schedule detail',
      (tester) async {
        final fakeRepo = buildTodayRepo();
        await pumpAppAtWidth(tester, width: 400, schedulesRepo: fakeRepo);

        await tester.tap(find.byKey(const Key('quick_action_schedules')));
        await tester.pumpAndSettle();

        expect(find.byType(FScaffold), findsWidgets);
        expect(find.byKey(const Key('schedules_back_button')), findsOneWidget);
        expect(find.byType(FTextField), findsNothing);
        expect(find.byType(Scaffold), findsNothing);
        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(FilterChip), findsNothing);
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.byType(Card), findsNothing);

        final cardFinder = find.descendant(
          of: find.byType(SchedulesScreen),
          matching: find.byType(ScheduleAgendaCard),
        );
        await tester.tap(cardFinder.first);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('schedule_detail_back_button')),
          findsOneWidget,
        );
        expect(find.byType(Scaffold), findsNothing);
        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(Card), findsNothing);
      },
    );
  });
}
