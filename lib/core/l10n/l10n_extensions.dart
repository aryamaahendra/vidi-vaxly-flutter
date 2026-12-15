import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';

/// Convenience getter for [AppLocalizations] on [BuildContext].
///
/// Falls back to [AppLocalizationsEn] when a standalone widget test mounts
/// a widget without `AppLocalizations.localizationsDelegates`.
extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? AppLocalizationsEn();
}
