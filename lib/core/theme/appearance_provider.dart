import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_appearance.dart';

/// Manages the active color theme (Sage Botanical light vs Obsidian Violet dark).
class AppearanceNotifier extends Notifier<AppearanceState> {
  @override
  AppearanceState build() => const AppearanceState();

  void setColorTheme(ColorThemeId next) {
    if (state.colorTheme == next) return;
    state = state.copyWith(colorTheme: next);
  }

  void toggleTheme() {
    final next = state.isDark ? ColorThemeId.sage : ColorThemeId.obsidian;
    state = state.copyWith(colorTheme: next);
  }
}

/// Global provider for the app's active color palette.
final appearanceProvider =
    NotifierProvider<AppearanceNotifier, AppearanceState>(
      AppearanceNotifier.new,
    );
