import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/shell/raised_clean_bottom_nav.dart';
import 'package:my_app/app/theme.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildSubject({
    required NavTab currentTab,
    required ValueChanged<NavTab> onSelect,
    int overdueCount = 0,
    Brightness brightness = Brightness.light,
  }) {
    final theme = AppTheme.build(
      brightness == Brightness.dark ? ColorThemeId.obsidian : ColorThemeId.sage,
    );

    return MaterialApp(
      theme: theme,
      home: Scaffold(
        extendBody: true,
        body: const SizedBox.expand(),
        bottomNavigationBar: RaisedCleanBottomNav(
          currentTab: currentTab,
          onSelect: onSelect,
          overdueCount: overdueCount,
        ),
      ),
    );
  }

  group('RaisedCleanBottomNav', () {
    testWidgets('renders all 5 tabs and swaps outline/filled icons', (
      tester,
    ) async {
      NavTab? selected;
      await tester.pumpWidget(
        buildSubject(
          currentTab: NavTab.home,
          onSelect: (tab) => selected = tab,
        ),
      );

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Children'), findsOneWidget);
      expect(find.text('Scan'), findsNothing);
      expect(find.byIcon(Icons.qr_code_scanner_rounded), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Active Home uses filled icon; inactive Children uses outline icon
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.home_outlined), findsNothing);
      expect(find.byIcon(Icons.child_care_outlined), findsOneWidget);
      expect(find.byIcon(Icons.child_care_rounded), findsNothing);

      // Tap Children
      await tester.tap(find.text('Children'));
      await tester.pump();
      expect(selected, NavTab.children);
    });

    testWidgets('protruding top area of Scan button is hit-testable', (
      tester,
    ) async {
      NavTab? selected;
      await tester.pumpWidget(
        buildSubject(
          currentTab: NavTab.home,
          onSelect: (tab) => selected = tab,
        ),
      );

      final scanIconFinder = find.byIcon(Icons.qr_code_scanner_rounded);
      expect(scanIconFinder, findsOneWidget);

      final scanContainerFinder = find.ancestor(
        of: scanIconFinder,
        matching: find.byType(Container),
      );
      final scanRect = tester.getRect(scanContainerFinder.first);
      // Tap 4px below the top edge of the 58x58 raised button (well inside the 18px protrusion)
      await tester.tapAt(Offset(scanRect.center.dx, scanRect.top + 4));
      await tester.pump();

      expect(selected, NavTab.scan);
    });

    testWidgets('shows overdue badge only when overdueCount > 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          currentTab: NavTab.home,
          onSelect: (_) {},
          overdueCount: 0,
        ),
      );
      expect(find.text('5'), findsNothing);

      await tester.pumpWidget(
        buildSubject(
          currentTab: NavTab.home,
          onSelect: (_) {},
          overdueCount: 5,
        ),
      );
      await tester.pump();
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('applies dark Sage Dark tokens when brightness is dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(
          currentTab: NavTab.home,
          onSelect: (_) {},
          brightness: Brightness.dark,
        ),
      );

      final homeLabel = tester.widget<Text>(find.text('Home'));
      expect(homeLabel.style?.color, RaisedNavColors.dark.activeText);
    });

    testWidgets('Scan button uses softer primary color and black border', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(currentTab: NavTab.home, onSelect: (_) {}),
      );

      final scanContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.byIcon(Icons.qr_code_scanner_rounded),
              matching: find.byType(Container),
            )
            .first,
      );
      final decoration = scanContainer.decoration! as BoxDecoration;
      final tokens = AppVisualTokens.resolve(ColorThemeId.sage);
      expect(decoration.color, tokens.accent);
      expect(
        decoration.border,
        Border.all(color: tokens.borderColor, width: tokens.borderWidth),
      );
    });
  });
}
