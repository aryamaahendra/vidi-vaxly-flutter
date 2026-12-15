import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the user's selected UI [Locale] (`en` or `id`) in
/// [FlutterSecureStorage].
///
/// Fails softly (returning `null` / no-op) if platform storage is unavailable
/// such as in widget tests without mocked method channels.
class LocaleStorage {
  LocaleStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _localeKey = 'app_ui_locale';

  final FlutterSecureStorage _storage;

  /// Reads the previously saved locale, or `null` if unset or unreadable.
  Future<Locale?> readLocale() async {
    try {
      final raw = await _storage.read(key: _localeKey);
      return switch (raw) {
        'id' => const Locale('id'),
        'en' => const Locale('en'),
        _ => null,
      };
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Persists [locale] for future app restarts.
  Future<void> saveLocale(Locale locale) async {
    try {
      await _storage.write(key: _localeKey, value: locale.languageCode);
    } on MissingPluginException {
      // Ignore in widget/unit test environments without platform channels.
    } on PlatformException {
      // Locale preference is non-critical; never crash on storage failure.
    }
  }
}

/// Provider for [LocaleStorage], overridable in tests.
final localeStorageProvider = Provider<LocaleStorage>((ref) => LocaleStorage());
