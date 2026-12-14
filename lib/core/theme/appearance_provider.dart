import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_appearance.dart';
import 'appearance_storage.dart';

/// Manages the active color theme (Sage Botanical light vs Obsidian Violet dark).
class AppearanceNotifier extends Notifier<AppearanceState> {
  bool _hasUserOverride = false;

  @override
  AppearanceState build() {
    _hasUserOverride = false;
    unawaited(Future.microtask(_loadSavedTheme));
    return const AppearanceState();
  }

  Future<void> _loadSavedTheme() async {
    final saved = await ref.read(appearanceStorageProvider).readTheme();
    if (!ref.mounted || _hasUserOverride || saved == null) return;
    if (state.colorTheme != saved) {
      state = state.copyWith(colorTheme: saved);
    }
  }

  void setColorTheme(ColorThemeId next) {
    _hasUserOverride = true;
    if (state.colorTheme == next) return;
    state = state.copyWith(colorTheme: next);
    unawaited(ref.read(appearanceStorageProvider).saveTheme(next));
  }

  void toggleTheme() {
    final next = state.isDark ? ColorThemeId.sage : ColorThemeId.obsidian;
    setColorTheme(next);
  }
}

/// Global provider for the app's active color palette.
final appearanceProvider =
    NotifierProvider<AppearanceNotifier, AppearanceState>(
      AppearanceNotifier.new,
    );
