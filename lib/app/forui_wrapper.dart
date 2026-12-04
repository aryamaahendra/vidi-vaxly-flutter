import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'theme.dart';

/// Shared Forui wrapper for widget previews and tests, supplying
/// [ProviderScope], [FLocalizations], and [FTheme] inside the invisible
/// Material shell.
class ForuiWrapper extends StatelessWidget {
  const ForuiWrapper({
    required this.child,
    this.colorTheme = ColorThemeId.sage,
    this.overrides = const [],
    super.key,
  });

  final Widget child;
  final ColorThemeId colorTheme;
  final List<Override> overrides;

  @override
  Widget build(BuildContext context) {
    final foruiTheme = AppTheme.buildForui(colorTheme);

    return ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        localizationsDelegates: FLocalizations.localizationsDelegates,
        supportedLocales: FLocalizations.supportedLocales,
        theme: foruiTheme.toApproximateMaterialTheme(),
        builder: (context, innerChild) => FTheme(
          data: foruiTheme,
          child: FToaster(child: innerChild ?? const SizedBox.shrink()),
        ),
        home: child,
      ),
    );
  }
}
