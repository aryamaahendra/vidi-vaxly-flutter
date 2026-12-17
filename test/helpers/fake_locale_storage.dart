import 'dart:async';
import 'dart:ui';

import 'package:my_app/core/l10n/locale_storage.dart';

class FakeLocaleStorage extends LocaleStorage {
  FakeLocaleStorage({this.stored, this.readCompleter});

  Locale? stored;
  final Completer<Locale?>? readCompleter;

  @override
  Future<Locale?> readLocale() async {
    if (readCompleter != null) {
      return readCompleter!.future;
    }
    return stored;
  }

  @override
  Future<void> saveLocale(Locale locale) async {
    stored = locale;
  }
}

final fakeLocaleStorageOverride = localeStorageProvider.overrideWith(
  (ref) => FakeLocaleStorage(),
);
