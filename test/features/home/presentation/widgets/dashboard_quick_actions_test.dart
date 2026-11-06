import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/features/home/presentation/widgets/dashboard_quick_actions.dart';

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
                const Scaffold(body: DashboardQuickActions()),
          ),
          GoRoute(
            path: '/scan',
            builder: (context, state) {
              navigatedRoute = '/scan';
              return const Scaffold(body: Text('Scan Screen'));
            },
          ),
          GoRoute(
            path: '/children/new',
            builder: (context, state) {
              navigatedRoute = '/children/new';
              return const Scaffold(body: Text('Register Child Screen'));
            },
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

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('quick_action_scan')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_register')), findsOneWidget);
      expect(find.byKey(const Key('quick_action_schedules')), findsOneWidget);

      await tester.tap(find.byKey(const Key('quick_action_schedules')));
      await tester.pumpAndSettle();

      expect(navigatedRoute, '/schedules');
    },
  );
}
