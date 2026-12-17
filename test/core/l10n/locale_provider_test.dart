import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:my_app/core/l10n/locale_provider.dart';
import 'package:my_app/core/l10n/locale_storage.dart';

import '../../helpers/fake_locale_storage.dart';

void main() {
  group('localeProvider first-launch device locale resolution', () {
    test('resolves Indonesian device locale (id / id_ID) to Locale("id")', () {
      final storage = FakeLocaleStorage();
      final container = ProviderContainer(
        overrides: [
          localeStorageProvider.overrideWithValue(storage),
          deviceLocaleProvider.overrideWithValue(const Locale('id', 'ID')),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(localeProvider), const Locale('id'));
    });

    test(
      'resolves non-Indonesian device locale (e.g. fr, en) to Locale("en")',
      () {
        for (final deviceLocale in const [
          Locale('en', 'US'),
          Locale('fr', 'FR'),
          Locale('ja'),
        ]) {
          final storage = FakeLocaleStorage();
          final container = ProviderContainer(
            overrides: [
              localeStorageProvider.overrideWithValue(storage),
              deviceLocaleProvider.overrideWithValue(deviceLocale),
            ],
          );
          addTearDown(container.dispose);

          expect(
            container.read(localeProvider),
            const Locale('en'),
            reason: 'Expected $deviceLocale to fall back to Locale("en")',
          );
        }
      },
    );
  });

  group('localeProvider persistence & user override', () {
    test(
      'restores saved locale from LocaleStorage on startup over device locale',
      () async {
        final storage = FakeLocaleStorage(stored: const Locale('id'));
        final container = ProviderContainer(
          overrides: [
            localeStorageProvider.overrideWithValue(storage),
            deviceLocaleProvider.overrideWithValue(const Locale('en', 'US')),
          ],
        );
        addTearDown(container.dispose);

        expect(container.read(localeProvider), const Locale('en'));
        await Future<void>.delayed(Duration.zero);

        expect(container.read(localeProvider), const Locale('id'));
      },
    );

    test('persists setLocale across container restarts', () async {
      final storage = FakeLocaleStorage();
      final first = ProviderContainer(
        overrides: [
          localeStorageProvider.overrideWithValue(storage),
          deviceLocaleProvider.overrideWithValue(const Locale('en')),
        ],
      );
      first.read(localeProvider.notifier).setLocale(const Locale('id'));
      await Future<void>.delayed(Duration.zero);
      expect(storage.stored, const Locale('id'));
      first.dispose();

      final second = ProviderContainer(
        overrides: [
          localeStorageProvider.overrideWithValue(storage),
          deviceLocaleProvider.overrideWithValue(const Locale('en')),
        ],
      );
      addTearDown(second.dispose);
      second.read(localeProvider);
      await Future<void>.delayed(Duration.zero);

      expect(second.read(localeProvider), const Locale('id'));
    });

    test('user override takes precedence over delayed storage load', () async {
      final completer = Completer<Locale?>();
      final storage = FakeLocaleStorage(readCompleter: completer);
      final container = ProviderContainer(
        overrides: [
          localeStorageProvider.overrideWithValue(storage),
          deviceLocaleProvider.overrideWithValue(const Locale('en')),
        ],
      );
      addTearDown(container.dispose);

      // User explicitly switches to Indonesian before async storage completes.
      container.read(localeProvider.notifier).setLocale(const Locale('id'));
      expect(container.read(localeProvider), const Locale('id'));

      // Delayed storage resolves with older English preference.
      completer.complete(const Locale('en'));
      await Future<void>.delayed(Duration.zero);

      expect(container.read(localeProvider), const Locale('id'));
    });

    test('explicitly selecting current device default locale still persists choice', () async {
      final storage = FakeLocaleStorage();
      final container = ProviderContainer(
        overrides: [
          localeStorageProvider.overrideWithValue(storage),
          deviceLocaleProvider.overrideWithValue(const Locale('id')),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(localeProvider), const Locale('id'));
      container.read(localeProvider.notifier).setLocale(const Locale('id'));
      await Future<void>.delayed(Duration.zero);

      expect(await storage.readLocale(), const Locale('id'));
    });
  });
}
