import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import 'package:my_app/app/shell/app_shell.dart';
import 'package:my_app/shared/providers/overdue_badge_provider.dart';

import '../../helpers/forui_test_wrapper.dart';

Widget _buildShellApp({required double width, int overdueCount = 0}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          for (final dest in appDestinations)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: dest.route,
                  builder: (context, state) =>
                      Center(child: Text('Page: ${dest.label}')),
                ),
              ],
            ),
        ],
      ),
    ],
  );

  return ForuiTestWrapper(
    overrides: [overdueBadgeCountProvider.overrideWith((ref) => overdueCount)],
    child: MediaQuery(
      data: MediaQueryData(size: Size(width, 800)),
      child: SizedBox(
        width: width,
        height: 800,
        child: Router.withConfig(config: router),
      ),
    ),
  );
}

void main() {
  group('AppShell 2-state adaptive navigation', () {
    testWidgets(
      '400px renders icon-only floating dock with overdue badge and switches branches',
      (tester) async {
        await tester.pumpWidget(_buildShellApp(width: 400, overdueCount: 7));
        await tester.pumpAndSettle();

        expect(find.byType(FBottomNavigationBar), findsNothing);
        expect(find.byType(FSidebar), findsNothing);
        expect(find.byIcon(FLucideIcons.triangleAlert), findsOneWidget);
        expect(find.byIcon(FLucideIcons.alertCircle), findsNothing);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('Page: Dashboard'), findsOneWidget);
        expect(find.text('Children'), findsNothing);

        final badgeBox = tester.widget<DecoratedBox>(
          find.descendant(
            of: find.byType(FBadge),
            matching: find.byType(DecoratedBox),
          ),
        );
        final decoration = badgeBox.decoration as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
        expect(decoration.color?.a, 1.0);

        await tester.tap(find.byIcon(FLucideIcons.users));
        await tester.pumpAndSettle();
        expect(find.text('Page: Children'), findsOneWidget);
      },
    );

    testWidgets('caps overdue badge indicator at 99 when count exceeds 99', (
      tester,
    ) async {
      await tester.pumpWidget(_buildShellApp(width: 400, overdueCount: 120));
      await tester.pumpAndSettle();

      expect(find.text('99'), findsOneWidget);
      expect(find.text('120'), findsNothing);
    });

    testWidgets('shows exact overdue badge count when count is 99', (
      tester,
    ) async {
      await tester.pumpWidget(_buildShellApp(width: 400, overdueCount: 99));
      await tester.pumpAndSettle();

      expect(find.text('99'), findsOneWidget);
      expect(find.text('99+'), findsNothing);
    });

    for (final width in [700.0, 1000.0, 1400.0]) {
      testWidgets(
        '${width.toInt()}px renders FSidebar and switches branches without overflow',
        (tester) async {
          await tester.pumpWidget(
            _buildShellApp(width: width, overdueCount: 3),
          );
          await tester.pumpAndSettle();

          expect(find.byType(FSidebar), findsOneWidget);
          expect(find.byType(FBottomNavigationBar), findsNothing);
          expect(find.text('3'), findsOneWidget);
          expect(find.text('Page: Dashboard'), findsOneWidget);

          await tester.tap(find.text('Overdue'));
          await tester.pumpAndSettle();
          expect(find.text('Page: Overdue'), findsOneWidget);
        },
      );
    }
  });
}
