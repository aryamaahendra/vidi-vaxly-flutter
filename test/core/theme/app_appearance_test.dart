import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/theme.dart';
import 'package:my_app/core/theme/appearance_provider.dart';
import 'package:my_app/core/theme/appearance_storage.dart';

class _InMemoryAppearanceStorage extends AppearanceStorage {
  _InMemoryAppearanceStorage({this.stored});

  ColorThemeId? stored;

  @override
  Future<ColorThemeId?> readTheme() async => stored;

  @override
  Future<void> saveTheme(ColorThemeId theme) async {
    stored = theme;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('appearanceProvider', () {
    test('initializes with Sage Botanical light theme and Plush radii', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final state = container.read(appearanceProvider);
      expect(state.colorTheme, ColorThemeId.sage);
      expect(state.isDark, isFalse);

      final tokens = AppVisualTokens.resolve(state.colorTheme);
      expect(tokens.cardRadius, 20.0);
      expect(tokens.buttonRadius, 16.0);
      expect(tokens.inputRadius, 15.0);
      expect(tokens.badgeRadius, 10.0);
      expect(tokens.heroRadius, 20.0);
      expect(tokens.modalRadius, 22.0);
      expect(tokens.innerRadius, 12.0);
      expect(tokens.brandMarkRadius, 12.0);
    });

    test('setColorTheme and toggleTheme switch between Sage and Obsidian', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(appearanceProvider.notifier);

      notifier.setColorTheme(ColorThemeId.obsidian);
      var state = container.read(appearanceProvider);
      expect(state.colorTheme, ColorThemeId.obsidian);
      expect(state.isDark, isTrue);

      // Setting the same theme is a no-op.
      notifier.setColorTheme(ColorThemeId.obsidian);
      expect(
        container.read(appearanceProvider).colorTheme,
        ColorThemeId.obsidian,
      );

      notifier.toggleTheme();
      state = container.read(appearanceProvider);
      expect(state.colorTheme, ColorThemeId.sage);
      expect(state.isDark, isFalse);

      notifier.toggleTheme();
      state = container.read(appearanceProvider);
      expect(state.colorTheme, ColorThemeId.obsidian);
      expect(state.isDark, isTrue);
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

  group('AppTheme.buildForui (Sage Botanical & Obsidian Violet)', () {
    for (final colorTheme in ColorThemeId.values) {
      testWidgets('builds Classic + Plush for ${colorTheme.name}', (
        tester,
      ) async {
        final meta = getColorThemeMeta(colorTheme);
        final theme = AppTheme.buildForui(colorTheme);

        expect(theme.colors.brightness, meta.brightness);

        final tokens = theme.extension<AppVisualTokens>();
        expect(tokens, isNotNull);
        expect(tokens.colorTheme, colorTheme);
        expect(tokens.brightness, meta.brightness);
        expect(tokens.cardRadius, 20.0);

        final statusColors = theme.extension<ClinicalStatusColors>();
        expect(statusColors, isNotNull);
      });
    }
  });

  group('AppTheme.buildForui (Sage Botanical & Obsidian Violet)', () {
    for (final colorTheme in ColorThemeId.values) {
      testWidgets('builds Forui touch theme for ${colorTheme.name}', (
        tester,
      ) async {
        final meta = getColorThemeMeta(colorTheme);
        final expectedTokens = AppVisualTokens.resolve(colorTheme);
        final fTheme = AppTheme.buildForui(colorTheme);

        expect(fTheme, isA<FThemeData>());
        expect(fTheme.colors.brightness, meta.brightness);
        expect(fTheme.colors.background, expectedTokens.paper);
        expect(fTheme.colors.foreground, expectedTokens.ink);
        expect(fTheme.colors.primary, expectedTokens.primary);
        expect(fTheme.colors.primaryForeground, expectedTokens.onPrimary);
        expect(fTheme.colors.card, expectedTokens.surface);
        expect(fTheme.colors.border, expectedTokens.borderColor);
        expect(fTheme.style.borderWidth, 1.5);
        expect(fTheme.style.shadow, isEmpty);
        expect(fTheme.style.focusedOutlineStyle.color, expectedTokens.tealDeep);
        expect(
          fTheme.typography.body.fontFamily,
          isNot(FTypeface.defaultFontFamily),
        );
        expect(
          fTheme.typography.display.fontFamily,
          isNot(FTypeface.defaultFontFamily),
        );

        final tokens = fTheme.extension<AppVisualTokens>();
        expect(tokens.colorTheme, colorTheme);
        expect(tokens.brightness, meta.brightness);

        final statusColors = fTheme.extension<ClinicalStatusColors>();
        expect(statusColors.upToDate, expectedTokens.tealDeep);
        expect(statusColors.overdue, expectedTokens.crimson);
        expect(statusColors.dueSoon, expectedTokens.warnBar);
        expect(statusColors.draft, expectedTokens.inkMuted);
        expect(statusColors.committed, expectedTokens.skyText);
      });
    }
  });

  group('appearanceProvider persistence', () {
    test('restores saved theme from AppearanceStorage on startup', () async {
      final storage = _InMemoryAppearanceStorage(stored: ColorThemeId.obsidian);
      final container = ProviderContainer(
        overrides: [appearanceStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);

      expect(container.read(appearanceProvider).colorTheme, ColorThemeId.sage);
      await Future<void>.delayed(Duration.zero);

      expect(
        container.read(appearanceProvider).colorTheme,
        ColorThemeId.obsidian,
      );
    });

    test('persists theme changes across container restarts', () async {
      final storage = _InMemoryAppearanceStorage();
      final firstContainer = ProviderContainer(
        overrides: [appearanceStorageProvider.overrideWithValue(storage)],
      );
      firstContainer.read(appearanceProvider.notifier).toggleTheme();
      await Future<void>.delayed(Duration.zero);
      expect(storage.stored, ColorThemeId.obsidian);
      firstContainer.dispose();

      final secondContainer = ProviderContainer(
        overrides: [appearanceStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(secondContainer.dispose);
      secondContainer.read(appearanceProvider);
      await Future<void>.delayed(Duration.zero);

      expect(
        secondContainer.read(appearanceProvider).colorTheme,
        ColorThemeId.obsidian,
      );
    });
  });
}
