import 'dart:async';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'locale_storage.dart';

/// Resolves any [Locale] to one of the app's supported UI locales:
/// `id` -> `Locale('id')`, any other locale -> `Locale('en')`.
Locale resolveSupportedLocale(Locale deviceLocale) {
  return deviceLocale.languageCode == 'id'
      ? const Locale('id')
      : const Locale('en');
}

/// Provides the current device locale, overridable in unit and widget tests.
final deviceLocaleProvider = Provider<Locale>(
  (ref) => PlatformDispatcher.instance.locale,
);

/// Manages the active UI [Locale] (`en` or `id`) with local persistence.
class LocaleNotifier extends Notifier<Locale> {
  Locale? _preference;

  @override
  Locale build() {
    if (_preference != null) return _preference!;
    unawaited(Future.microtask(_loadSavedLocale));
    return resolveSupportedLocale(ref.watch(deviceLocaleProvider));
  }

  Future<void> _loadSavedLocale() async {
    final saved = await ref.read(localeStorageProvider).readLocale();
    if (!ref.mounted || _preference != null || saved == null) return;
    final normalized = resolveSupportedLocale(saved);
    _preference = normalized;
    if (state != normalized) {
      state = normalized;
    }
  }

  /// Switches the active UI locale and persists it locally.
  void setLocale(Locale next) {
    final normalized = resolveSupportedLocale(next);
    _preference = normalized;
    if (state != normalized) {
      state = normalized;
    }
    unawaited(ref.read(localeStorageProvider).saveLocale(normalized));
  }
}

/// Global provider for the app's active UI [Locale].
final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);
