import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/app.dart';
import 'package:forui/forui.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/home/presentation/widgets/dashboard_quick_actions.dart';
import 'package:aldol/features/schedules/presentation/views/schedules_screen.dart';
import 'package:aldol/features/schedules/presentation/widgets/schedule_card.dart';
import 'package:aldol/features/schedules/presentation/widgets/schedule_table_row.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';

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
        final fakeRepo = FakePosyanduSchedulesRepository();
        await pumpAppAtWidth(tester, width: 400, schedulesRepo: fakeRepo);

        // Verify dashboard quick actions contain Posyandu Schedules
        expect(find.byType(DashboardQuickActions), findsOneWidget);
        expect(find.byKey(const Key('quick_action_schedules')), findsOneWidget);

        // Tap quick action to navigate to /schedules
        await tester.tap(find.byKey(const Key('quick_action_schedules')));
        await tester.pumpAndSettle();

        // Verify SchedulesScreen mounted
        expect(find.byType(SchedulesScreen), findsOneWidget);
        expect(find.text('Posyandu Schedules'), findsOneWidget);

        // Verify shell navigation remains visible on compact (floating dock)
        expect(find.byKey(const Key('compact_floating_dock')), findsOneWidget);

        // Tap back button in AppBar
        await tester.tap(find.byKey(const Key('schedules_back_button')));
        await tester.pumpAndSettle();

        // Verify returned to home dashboard
        expect(find.byType(DashboardQuickActions), findsOneWidget);
      },
    );

    testWidgets('Responsive switch at 400, 700, 1000, and 1400 px', (
      tester,
    ) async {
      final fakeRepo = FakePosyanduSchedulesRepository();

      for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
        await pumpAppAtWidth(tester, width: width, schedulesRepo: fakeRepo);

        // Open schedules
        await tester.tap(find.byKey(const Key('quick_action_schedules')));
        await tester.pumpAndSettle();

        expect(find.byType(SchedulesScreen), findsOneWidget);

        // Sidebar takes 256px at >= 600px, so remaining width at 1000px is
        // < 780px (cards), while 1400px fits the full table.
        if (width < 1100) {
          expect(
            find.byType(ScheduleCard),
            findsOneWidget,
            reason: 'At width $width, ScheduleCard should render',
          );
          expect(
            find.byType(ScheduleTableRow),
            findsNothing,
            reason: 'At width $width, ScheduleTableRow should NOT render',
          );
        } else {
          expect(
            find.byType(ScheduleTableRow),
            findsOneWidget,
            reason: 'At width $width, ScheduleTableRow should render',
          );
          expect(
            find.byType(ScheduleCard),
            findsNothing,
            reason: 'At width $width, ScheduleCard should NOT render',
          );
        }

        // Return to home
        await tester.tap(find.byKey(const Key('schedules_back_button')));
        await tester.pumpAndSettle();
      }
    });

    testWidgets(
      'SchedulesScreen uses Forui widgets (no Material UI) and handles search, filters, and detail navigation',
      (tester) async {
        final fakeRepo = FakePosyanduSchedulesRepository();
        await pumpAppAtWidth(tester, width: 400, schedulesRepo: fakeRepo);

        await tester.tap(find.byKey(const Key('quick_action_schedules')));
        await tester.pumpAndSettle();

        expect(find.byType(FScaffold), findsWidgets);
        expect(find.byKey(const Key('schedules_back_button')), findsOneWidget);
        expect(find.byType(FTextField), findsOneWidget);
        expect(find.byType(Scaffold), findsNothing);
        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(FilterChip), findsNothing);
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.byType(Card), findsNothing);

        // Tap first schedule card to open ScheduleDetailScreen
        await tester.tap(find.byType(ScheduleCard).first);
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
