import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/theme.dart';
import 'package:my_app/core/theme/appearance_provider.dart';
import 'package:my_app/shared/widgets/appearance_switcher.dart';

Widget _buildTestApp({required Widget home}) {
  return ProviderScope(
    child: Consumer(
      builder: (context, ref, _) {
        final appearance = ref.watch(appearanceProvider);
        return MaterialApp(
          theme: AppTheme.build(
            appearance.variant,
            appearance.colorTheme,
            classicRadius: appearance.classicRadius,
          ),
          home: home,
        );
      },
    ),
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppearanceSettingsSection', () {
    testWidgets('switches UI style and dark color theme live', (tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          home: const Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: AppearanceSettingsSection(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(AppearanceSettingsSection));
      final container = ProviderScope.containerOf(element);

      expect(container.read(appearanceProvider).variant, UiVariant.soft);
      expect(container.read(appearanceProvider).colorTheme, ColorThemeId.sage);
      expect(container.read(appearanceProvider).isDark, isFalse);

      await tester.tap(find.text('Classic'));
      await tester.pumpAndSettle();
      expect(container.read(appearanceProvider).variant, UiVariant.classic);
      expect(find.text('Classic active'), findsOneWidget);
      expect(find.text('Classic Corner Radius'), findsOneWidget);

      await tester.tap(find.text('Plush'));
      await tester.pumpAndSettle();
      expect(
        container.read(appearanceProvider).classicRadius,
        ClassicRadius.plush,
      );

      await tester.tap(find.text('Soft Care'));
      await tester.pumpAndSettle();
      expect(container.read(appearanceProvider).variant, UiVariant.soft);
      expect(find.text('Soft Care active'), findsOneWidget);
      expect(find.text('Classic Corner Radius'), findsNothing);

      await tester.ensureVisible(find.text('Midnight Teal'));
      await tester.tap(find.text('Midnight Teal'));
      await tester.pumpAndSettle();

      final updated = container.read(appearanceProvider);
      expect(updated.colorTheme, ColorThemeId.midnight);
      expect(updated.isDark, isTrue);
      expect(tester.takeException(), isNull);
    });
  });

  group('CompactAppearanceButton', () {
    testWidgets(
      'opens quick switcher and updates style and theme without overflow on 360px viewport',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _buildTestApp(
            home: Scaffold(
              appBar: AppBar(
                title: const Text('Clinical'),
                actions: const [
                  Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: CompactAppearanceButton(),
                  ),
                ],
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final buttonFinder = find.byType(CompactAppearanceButton);
        expect(buttonFinder, findsOneWidget);

        await tester.tap(buttonFinder);
        await tester.pumpAndSettle();

        expect(find.text('Appearance'), findsOneWidget);

        final container = ProviderScope.containerOf(
          tester.element(buttonFinder),
        );

        await tester.tap(find.text('Classic'));
        await tester.pumpAndSettle();
        expect(container.read(appearanceProvider).variant, UiVariant.classic);
        expect(find.text('Classic Corners'), findsOneWidget);

        await tester.tap(find.text('Pill'));
        await tester.pumpAndSettle();
        expect(
          container.read(appearanceProvider).classicRadius,
          ClassicRadius.pill,
        );

        await tester.ensureVisible(find.text('Midnight'));
        await tester.tap(find.text('Midnight'));
        await tester.pumpAndSettle();

        final updated = container.read(appearanceProvider);
        expect(updated.colorTheme, ColorThemeId.midnight);
        expect(updated.isDark, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
