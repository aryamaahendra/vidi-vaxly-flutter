import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';

/// Convenience getter for [AppLocalizations] on [BuildContext].
extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
