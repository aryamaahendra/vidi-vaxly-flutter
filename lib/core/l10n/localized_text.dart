import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import 'l10n_extensions.dart';

/// Resolve text inside a persistent overlay so visible toasts follow language changes.
class LocalizedText extends StatelessWidget {
  const LocalizedText(this.message, {super.key});
  final String Function(AppLocalizations) message;

  @override
  Widget build(BuildContext context) => Text(message(context.l10n));
}
