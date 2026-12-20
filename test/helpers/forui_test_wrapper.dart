import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart';

import 'package:aldol/app/forui_wrapper.dart';

import 'fake_locale_storage.dart';

import 'package:aldol/app/theme.dart';

/// Shared test wrapper delegating to [ForuiWrapper] so widget tests and
/// `.preview.dart` files share one Forui theme and localization setup.
class ForuiTestWrapper extends StatelessWidget {
  const ForuiTestWrapper({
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
    return ForuiWrapper(
      colorTheme: colorTheme,
      locale: locale,
      overrides: [fakeLocaleStorageOverride, ...overrides],
      child: child,
    );
  }
}
