import 'dart:io';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Persists the user's selected UI [Locale] (`en` or `id`).
///
/// Fails softly (returning `null` / no-op) if platform storage is unavailable
/// such as in widget tests without mocked method channels.
class LocaleStorage {
  LocaleStorage({FlutterSecureStorage? storage, this.directoryProvider})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _localeKey = 'app_ui_locale';

  final FlutterSecureStorage _storage;

  final Future<Directory> Function()? directoryProvider;

  // Linux rewrites the whole keyring entry for a single preference. Keep
  // this non-sensitive language code separate from the session and DB key.
  Future<File> _localeFile() async {
    final directory =
        await (directoryProvider ?? getApplicationSupportDirectory)();
    return File('${directory.path}/$_localeKey');
  }

  /// Reads the previously saved locale, or `null` if unset or unreadable.
  Future<Locale?> readLocale() async {
    try {
      String? raw;
      if (Platform.isLinux) {
        final file = await _localeFile();
        if (await file.exists()) raw = await file.readAsString();
      }
      // Existing Linux installs can still read their previous preference.
      raw ??= await _storage.read(key: _localeKey);
      return switch (raw) {
        'id' => const Locale('id'),
        'en' => const Locale('en'),
        _ => null,
      };
    } on FileSystemException {
      return null;
    } on MissingPlatformDirectoryException {
      return null;
    } on FormatException {
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Persists [locale] for future app restarts.
  Future<void> saveLocale(Locale locale) async {
    try {
      if (Platform.isLinux) {
        final file = await _localeFile();
        await file.writeAsString(locale.languageCode);
        return;
      }
      await _storage.write(key: _localeKey, value: locale.languageCode);
    } on FileSystemException {
      // Keep the live selection if the preference cannot be saved.
    } on MissingPlatformDirectoryException {
      // The app support directory is unavailable.
    } on MissingPluginException {
      // Ignore in widget/unit test environments without platform channels.
    } on PlatformException {
      // Locale preference is non-critical; never crash on storage failure.
    }
  }
}

/// Provider for [LocaleStorage], overridable in tests.
final localeStorageProvider = Provider<LocaleStorage>((ref) => LocaleStorage());
