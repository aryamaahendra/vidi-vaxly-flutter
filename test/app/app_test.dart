import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/app.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/l10n/locale_provider.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/theme/appearance_provider.dart';
import 'package:my_app/l10n/app_localizations.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_locale_storage.dart';
import '../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('MyApp Seam 1 (Forui root, localizations & appearance)', () {
    testWidgets(
      'boots with Forui theme, FLocalizations, and updates brightness and clinical status colors on toggle',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Grab a context inside the routed page subtree.
        final navigatorFinder = find.byType(Navigator);
        expect(navigatorFinder, findsOneWidget);
        final context = tester.element(navigatorFinder.first);

        // Verify Forui theme is active with Sage Botanical (light) initially.
        final lightTheme = FTheme.of(context);
        expect(lightTheme.colors.brightness, Brightness.light);
        expect(
          lightTheme.extension<ClinicalStatusColors>().upToDate,
          AppVisualTokens.resolve(ColorThemeId.sage).tealDeep,
        );

        // Verify FLocalizations delegate is registered.
        expect(FLocalizations.of(context), isNotNull);

        // Toggle appearance to Obsidian Violet (dark).
        final container = ProviderScope.containerOf(context);
        container.read(appearanceProvider.notifier).toggleTheme();
        await tester.pumpAndSettle();

        final darkTheme = FTheme.of(context);
        expect(darkTheme.colors.brightness, Brightness.dark);
        expect(
          darkTheme.extension<ClinicalStatusColors>().upToDate,
          AppVisualTokens.resolve(ColorThemeId.obsidian).tealDeep,
        );
        expect(
          darkTheme.extension<ClinicalStatusColors>().overdue,
          AppVisualTokens.resolve(ColorThemeId.obsidian).crimson,
        );
      },
    );

    testWidgets(
      'updates both AppLocalizations and FLocalizations live when localeProvider changes',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              deviceLocaleProvider.overrideWithValue(const Locale('en')),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        final navigatorFinder = find.byType(Navigator);
        final context = tester.element(navigatorFinder.first);

        expect(AppLocalizations.of(context)?.localeName, 'en');
        expect(FLocalizations.of(context)?.localeName, 'en');

        final container = ProviderScope.containerOf(context);
        container.read(localeProvider.notifier).setLocale(const Locale('id'));
        await tester.pumpAndSettle();

        expect(AppLocalizations.of(context)?.localeName, 'id');
        expect(FLocalizations.of(context)?.localeName, 'id');

        container.read(localeProvider.notifier).setLocale(const Locale('en'));
        await tester.pumpAndSettle();

        expect(AppLocalizations.of(context)?.localeName, 'en');
        expect(FLocalizations.of(context)?.localeName, 'en');
      },
    );
  });
}
