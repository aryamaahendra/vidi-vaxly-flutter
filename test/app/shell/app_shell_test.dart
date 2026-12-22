import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import 'package:aldol/app/shell/app_shell.dart';
import 'package:aldol/shared/providers/overdue_badge_provider.dart';

import '../../helpers/forui_test_wrapper.dart';

Widget _buildShellApp({
  required double width,
  int overdueCount = 0,
  EdgeInsets viewInsets = EdgeInsets.zero,
  Locale? locale,
  Widget? homeChild,
}) {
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
                      dest.route == '/home' && homeChild != null
                      ? homeChild
                      : Center(child: Text('Page: ${dest.label}')),
                ),
              ],
            ),
        ],
      ),
    ],
  );

  return ForuiTestWrapper(
    locale: locale,
    overrides: [overdueBadgeCountProvider.overrideWith((ref) => overdueCount)],
    child: MediaQuery(
      data: MediaQueryData(size: Size(width, 800), viewInsets: viewInsets),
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
        expect(find.byKey(const Key('connectivity_status_bar')), findsNothing);
        expect(find.byKey(const Key('connectivity_status_card')), findsNothing);
        expect(find.byIcon(RemixIcons.alert_line), findsOneWidget);
        expect(find.byIcon(RemixIcons.error_warning_line), findsNothing);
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

        await tester.tap(find.byIcon(RemixIcons.group_line));
        await tester.pumpAndSettle();
        expect(find.text('Page: Children'), findsOneWidget);
      },
    );

    testWidgets('caps overdue badge indicator at 99+ when count exceeds 99', (
      tester,
    ) async {
      await tester.pumpWidget(_buildShellApp(width: 400, overdueCount: 120));
      await tester.pumpAndSettle();

      expect(find.text('99+'), findsOneWidget);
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

    testWidgets(
      '400px with open keyboard insets child FScaffold once and keeps dock at bottom',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          _buildShellApp(
            width: 400,
            viewInsets: const EdgeInsets.only(bottom: 300),
            homeChild: FScaffold(
              childPad: false,
              child: const SizedBox.expand(key: Key('inner_scaffold_body')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bodyRect = tester.getRect(
          find.byKey(const Key('inner_scaffold_body')),
        );
        final dockRect = tester.getRect(
          find.byKey(const Key('compact_floating_dock')),
        );

        // Child FScaffold should resize once for the 300px keyboard (800 - 300 = 500).
        expect(bodyRect.height, 500);
        // Floating dock stays at the bottom (behind the keyboard), not pushed above 500.
        expect(dockRect.bottom, 800);
      },
    );

    testWidgets(
      '700px renders localized Indonesian sidebar labels when locale is id',
      (tester) async {
        await tester.pumpWidget(
          _buildShellApp(width: 700, locale: const Locale('id')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Beranda'), findsOneWidget);
        expect(find.text('Pindai'), findsOneWidget);
        expect(find.text('Anak'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('Profil'), findsOneWidget);
      },
    );
  });
}
