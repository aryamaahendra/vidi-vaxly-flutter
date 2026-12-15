import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/locale_provider.dart';
import '../l10n/app_localizations.dart';
import 'theme.dart';

/// Shared Forui wrapper for widget previews and tests, supplying
/// [ProviderScope], [AppLocalizations], [FLocalizations], and [FTheme] inside
/// the invisible Material shell.
class ForuiWrapper extends StatelessWidget {
  const ForuiWrapper({
    required this.child,
    this.colorTheme = ColorThemeId.sage,
    this.locale,
    this.overrides = const [],
    super.key,
  });

  final Widget child;
  final ColorThemeId colorTheme;
  final Locale? locale;
  final List<Override> overrides;

  @override
  Widget build(BuildContext context) {
    final foruiTheme = AppTheme.buildForui(colorTheme);

    return ProviderScope(
      overrides: overrides,
      child: _LocalizedForuiShell(
        foruiTheme: foruiTheme,
        localeOverride: locale,
        child: child,
      ),
    );
  }
}

class _LocalizedForuiShell extends ConsumerWidget {
  const _LocalizedForuiShell({
    required this.foruiTheme,
    required this.localeOverride,
    required this.child,
  });

  final FThemeData foruiTheme;
  final Locale? localeOverride;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeLocale = localeOverride ?? ref.watch(localeProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: activeLocale,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...FLocalizations.localizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: foruiTheme.toApproximateMaterialTheme(),
      builder: (context, innerChild) => FTheme(
        data: foruiTheme,
        child: FToaster(child: innerChild ?? const SizedBox.shrink()),
      ),
      home: child,
    );
  }
}
