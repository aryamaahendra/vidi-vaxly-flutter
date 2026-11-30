import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/theme.dart';
import 'package:my_app/core/theme/appearance_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('appearanceProvider', () {
    test('initializes with Soft Care and Sage Botanical', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(appearanceProvider);
      expect(state.variant, UiVariant.soft);
      expect(state.colorTheme, ColorThemeId.sage);
      expect(state.classicRadius, ClassicRadius.soft);
      expect(state.isSoft, isTrue);
      expect(state.isDark, isFalse);
    });

    test('setClassicRadius updates classicRadius and resolves tokens', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appearanceProvider.notifier);
      notifier.setClassicRadius(ClassicRadius.plush);
      expect(
        container.read(appearanceProvider).classicRadius,
        ClassicRadius.plush,
      );

      // Soft Care remains unchanged regardless of classicRadius.
      final softTokens = AppVisualTokens.resolve(
        UiVariant.soft,
        ColorThemeId.sage,
        classicRadius: ClassicRadius.crisp,
      );
      expect(softTokens.cardRadius, 22.0);
      expect(softTokens.buttonRadius, 16.0);

      // Classic resolves each profile accurately.
      final crispTokens = AppVisualTokens.resolve(
        UiVariant.classic,
        ColorThemeId.sage,
        classicRadius: ClassicRadius.crisp,
      );
      expect(crispTokens.cardRadius, 8.0);
      expect(crispTokens.buttonRadius, 6.0);

      final softClassicTokens = AppVisualTokens.resolve(
        UiVariant.classic,
        ColorThemeId.sage,
        classicRadius: ClassicRadius.soft,
      );
      expect(softClassicTokens.cardRadius, 14.0);
      expect(softClassicTokens.buttonRadius, 12.0);

      final pillTokens = AppVisualTokens.resolve(
        UiVariant.classic,
        ColorThemeId.sage,
        classicRadius: ClassicRadius.pill,
      );
      expect(pillTokens.cardRadius, 24.0);
      expect(pillTokens.buttonRadius, 999.0);
      expect(pillTokens.badgeRadius, 999.0);
    });

    test('setVariant and toggleVariant update UI style', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appearanceProvider.notifier);

      notifier.setVariant(UiVariant.classic);
      expect(container.read(appearanceProvider).variant, UiVariant.classic);
      expect(container.read(appearanceProvider).isSoft, isFalse);

      // Setting the same variant is a no-op.
      notifier.setVariant(UiVariant.classic);
      expect(container.read(appearanceProvider).variant, UiVariant.classic);

      notifier.toggleVariant();
      expect(container.read(appearanceProvider).variant, UiVariant.soft);

      notifier.toggleVariant();
      expect(container.read(appearanceProvider).variant, UiVariant.classic);
    });

    test('setColorTheme and nextColorTheme cycle through all themes', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appearanceProvider.notifier);

      notifier.setColorTheme(ColorThemeId.midnight);
      var state = container.read(appearanceProvider);
      expect(state.colorTheme, ColorThemeId.midnight);
      expect(state.isDark, isTrue);

      // Reset to first theme and cycle through all kColorThemes.
      notifier.setColorTheme(kColorThemes.first.id);
      for (var i = 1; i < kColorThemes.length; i++) {
        notifier.nextColorTheme();
        expect(
          container.read(appearanceProvider).colorTheme,
          kColorThemes[i].id,
        );
      }

      // Wraps back to the first theme.
      notifier.nextColorTheme();
      expect(
        container.read(appearanceProvider).colorTheme,
        kColorThemes.first.id,
      );
    });
  });

  group('Avatar helpers', () {
    test('getInitials handles empty, single-word, and multi-word names', () {
      expect(getInitials(''), '?');
      expect(getInitials('   '), '?');
      expect(getInitials('A'), 'A');
      expect(getInitials('Budi'), 'BU');
      expect(getInitials('Siti Aminah'), 'SA');
      expect(getInitials('  dr.   Siti   Aminah  '), 'DS');
    });

    test('getAvatarToneIndex is deterministic in range 0..4', () {
      const seeds = [
        '',
        'patient-001',
        'Siti Aminah',
        'Klinik Pratama Harapan',
        '1234567890',
      ];

      for (final seed in seeds) {
        final first = getAvatarToneIndex(seed);
        final second = getAvatarToneIndex(seed);
        expect(first, second);
        expect(first, inInclusiveRange(0, 4));
      }
    });
  });

  group('AppTheme.build (all 14 variant x colorTheme combinations)', () {
    for (final variant in UiVariant.values) {
      for (final colorTheme in ColorThemeId.values) {
        testWidgets('builds ${variant.name} + ${colorTheme.name}', (
          tester,
        ) async {
          final meta = getColorThemeMeta(colorTheme);
          final theme = AppTheme.build(variant, colorTheme);

          expect(theme.brightness, meta.brightness);

          final tokens = theme.extension<AppVisualTokens>();
          expect(tokens, isNotNull);
          expect(tokens!.variant, variant);
          expect(tokens.colorTheme, colorTheme);
          expect(tokens.brightness, meta.brightness);

          final statusColors = theme.extension<ClinicalStatusColors>();
          expect(statusColors, isNotNull);
        });
      }
    }
  });
}
