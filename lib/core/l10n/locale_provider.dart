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
  bool _hasUserOverride = false;

  @override
  Locale build() {
    _hasUserOverride = false;
    unawaited(Future.microtask(_loadSavedLocale));
    return resolveSupportedLocale(ref.read(deviceLocaleProvider));
  }

  Future<void> _loadSavedLocale() async {
    final saved = await ref.read(localeStorageProvider).readLocale();
    if (!ref.mounted || _hasUserOverride || saved == null) return;
    final normalized = resolveSupportedLocale(saved);
    if (state != normalized) {
      state = normalized;
    }
  }

  /// Switches the active UI locale and persists it locally.
  void setLocale(Locale next) {
    _hasUserOverride = true;
    final normalized = resolveSupportedLocale(next);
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
