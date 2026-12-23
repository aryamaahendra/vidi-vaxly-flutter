import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp;
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:aldol/app/forui_wrapper.dart';
import 'package:aldol/features/home/presentation/widgets/dashboard_quick_actions.dart';

import '../../../../helpers/forui_test_wrapper.dart';

void main() {
  testWidgets(
    'DashboardQuickActions renders all three quick actions and navigates to /schedules',
    (tester) async {
      String? navigatedRoute;

      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) =>
                const FScaffold(child: DashboardQuickActions()),
          ),
          GoRoute(
            path: '/scan',
            builder: (context, state) {
              navigatedRoute = '/scan';
              return const FScaffold(child: Text('Scan Screen'));
            },
          ),
          GoRoute(
            path: '/children/new',
            builder: (context, state) {
              navigatedRoute = '/children/new';
              return const FScaffold(child: Text('Register Child Screen'));
            },
          ),
          GoRoute(
            path: '/schedules',
            builder: (context, state) {
              navigatedRoute = '/schedules';
              return const FScaffold(child: Text('Schedules Screen'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: FLocalizations.localizationsDelegates,
          supportedLocales: FLocalizations.supportedLocales,
          builder: (context, child) =>
              ForuiWrapper(locale: const Locale('en'), child: child!),
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quick_action_scan')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_register')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_schedules')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_overdue')), findsOneWidget);

      await tester.tap(find.byKey(const Key('quick_action_schedules')));
      await tester.pumpAndSettle();

      expect(navigatedRoute, '/schedules');
    },
  );

  testWidgets(
    'DashboardQuickActions renders in compact (< 600px) and wide viewports without overflow',
    (tester) async {
      // 1. Compact viewport (400x800) -> Column layout
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const ForuiTestWrapper(child: DashboardQuickActions()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Column), findsWidgets);
      expect(find.byKey(const Key('quick_action_scan')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_register')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_schedules')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_overdue')), findsOneWidget);

      // 2. Wide viewport (900x600) -> Row layout
      tester.view.physicalSize = const Size(900, 600);
      await tester.pumpWidget(
        const ForuiTestWrapper(child: DashboardQuickActions()),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(Row), findsWidgets);
    },
  );
}
