import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_appearance.dart';

/// Manages the active UI style variant (Soft Care vs Classic) and color theme.
class AppearanceNotifier extends Notifier<AppearanceState> {
  @override
  AppearanceState build() => const AppearanceState();

  void setVariant(UiVariant next) {
    if (state.variant == next) return;
    state = state.copyWith(variant: next);
  }

  void toggleVariant() {
    final next = state.variant == UiVariant.soft
        ? UiVariant.classic
        : UiVariant.soft;
    state = state.copyWith(variant: next);
  }

  void setColorTheme(ColorThemeId next) {
    if (state.colorTheme == next) return;
    state = state.copyWith(colorTheme: next);
  }

  void setClassicRadius(ClassicRadius next) {
    if (state.classicRadius == next) return;
    state = state.copyWith(classicRadius: next);
  }

  void nextColorTheme() {
    final currentIndex = kColorThemes.indexWhere(
      (t) => t.id == state.colorTheme,
    );
    final nextIndex = currentIndex >= 0
        ? (currentIndex + 1) % kColorThemes.length
        : 0;
    state = state.copyWith(colorTheme: kColorThemes[nextIndex].id);
  }
}

/// Global provider for the app's active visual style and color palette.
final appearanceProvider =
    NotifierProvider<AppearanceNotifier, AppearanceState>(
      AppearanceNotifier.new,
    );
