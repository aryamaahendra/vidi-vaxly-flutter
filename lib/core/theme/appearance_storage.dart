import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_appearance.dart';

/// Persists the user's selected [ColorThemeId] in [FlutterSecureStorage].
///
/// Fails softly (returning `null` / no-op) if platform storage is unavailable
/// such as in widget tests without mocked method channels.
class AppearanceStorage {
  AppearanceStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _themeKey = 'appearance_color_theme';

  final FlutterSecureStorage _storage;

  /// Reads the previously saved theme, or `null` if unset or unreadable.
  Future<ColorThemeId?> readTheme() async {
    try {
      final raw = await _storage.read(key: _themeKey);
      if (raw == null) return null;
      for (final id in ColorThemeId.values) {
        if (id.name == raw) return id;
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Persists [theme] for future app restarts.
  Future<void> saveTheme(ColorThemeId theme) async {
    try {
      await _storage.write(key: _themeKey, value: theme.name);
    } on MissingPluginException {
      // Ignore in widget/unit test environments without platform channels.
    } on PlatformException {
      // Theme preference is non-critical; never crash on storage failure.
    }
  }
}

/// Provider for [AppearanceStorage], overridable in tests.
final appearanceStorageProvider = Provider<AppearanceStorage>(
  (ref) => AppearanceStorage(),
);
