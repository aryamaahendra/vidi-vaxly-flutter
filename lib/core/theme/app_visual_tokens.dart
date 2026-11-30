import 'dart:ui';

import 'package:flutter/material.dart';

import 'app_appearance.dart';

/// Foreground/background pair for deterministic initials avatars.
@immutable
class AvatarTone {
  const AvatarTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Complete visual design tokens ported from `vidi-vaxly-clinical/src/index.css`.
///
/// Covers all 2 UI styles (Soft Care & Classic) × 7 color themes (4 light + 3 dark).
@immutable
class AppVisualTokens extends ThemeExtension<AppVisualTokens> {
  const AppVisualTokens({
    required this.variant,
    required this.colorTheme,
    required this.brightness,
    required this.paper,
    required this.paperAlt,
    required this.surface,
    required this.surfaceGlass,
    required this.surfaceHover,
    required this.inputBg,
    required this.ink,
    required this.inkMuted,
    required this.onInk,
    required this.divider,
    required this.borderColor,
    required this.borderStrong,
    required this.borderWidth,
    required this.ringColor,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.primarySoftText,
    required this.primaryMist,
    required this.accent,
    required this.onAccent,
    required this.tealDeep,
    required this.ochre,
    required this.onOchre,
    required this.ochreSoft,
    required this.warnText,
    required this.warnIconBg,
    required this.warnBorder,
    required this.warnBar,
    required this.coral,
    required this.onCoral,
    required this.coralSoft,
    required this.crimson,
    required this.dangerIconBg,
    required this.dangerBorder,
    required this.skySoft,
    required this.skyText,
    required this.heroFrom,
    required this.heroTo,
    required this.heroText,
    required this.heroMuted,
    required this.heroCtaBg,
    required this.heroCtaText,
    required this.brandFrom,
    required this.brandTo,
    required this.brandDot,
    required this.classicBrandBg,
    required this.classicBrandInk,
    required this.classicBrandDot,
    required this.cardRadius,
    required this.buttonRadius,
    required this.inputRadius,
    required this.badgeRadius,
    required this.heroRadius,
    required this.modalRadius,
    this.classicRadius = ClassicRadius.soft,
    this.innerRadius = 10.0,
    this.brandMarkRadius = 8.0,
    required this.cardShadows,
    required this.heroShadows,
    required this.floatShadows,
    required this.avatarTones,
  });

  final UiVariant variant;
  final ColorThemeId colorTheme;
  final Brightness brightness;

  bool get isSoft => variant == UiVariant.soft;
  bool get isDark => brightness == Brightness.dark;

  // Surfaces & Inks
  final Color paper;
  final Color paperAlt;
  final Color surface;
  final Color surfaceGlass;
  final Color surfaceHover;
  final Color inputBg;
  final Color ink;
  final Color inkMuted;
  final Color onInk;
  final Color divider;

  // Borders & Focus Ring
  final Color borderColor;
  final Color borderStrong;
  final double borderWidth;
  final Color ringColor;

  // Brand & Accent
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color primarySoftText;
  final Color primaryMist;
  final Color accent;
  final Color onAccent;
  final Color tealDeep;

  // Semantic Warning / Danger / Sky
  final Color ochre;
  final Color onOchre;
  final Color ochreSoft;
  final Color warnText;
  final Color warnIconBg;
  final Color warnBorder;
  final Color warnBar;

  final Color coral;
  final Color onCoral;
  final Color coralSoft;
  final Color crimson;
  final Color dangerIconBg;
  final Color dangerBorder;

  final Color skySoft;
  final Color skyText;

  // Hero & BrandMark
  final Color heroFrom;
  final Color heroTo;
  final Color heroText;
  final Color heroMuted;
  final Color heroCtaBg;
  final Color heroCtaText;

  final Color brandFrom;
  final Color brandTo;
  final Color brandDot;
  final Color classicBrandBg;
  final Color classicBrandInk;
  final Color classicBrandDot;

  // Geometry & Shadows
  final ClassicRadius classicRadius;
  final double cardRadius;
  final double buttonRadius;
  final double inputRadius;
  final double badgeRadius;
  final double heroRadius;
  final double modalRadius;
  final double innerRadius;
  final double brandMarkRadius;
  final List<BoxShadow> cardShadows;
  final List<BoxShadow> heroShadows;
  final List<BoxShadow> floatShadows;

  // Avatar Tones
  final List<AvatarTone> avatarTones;

  static const List<AvatarTone> _lightAvatarTones = [
    AvatarTone(background: Color(0xFFDCF5EE), foreground: Color(0xFF0A6356)),
    AvatarTone(background: Color(0xFFE1F0FF), foreground: Color(0xFF1D548A)),
    AvatarTone(background: Color(0xFFFEF0D7), foreground: Color(0xFF9A4D0D)),
    AvatarTone(background: Color(0xFFEDE9FE), foreground: Color(0xFF53389E)),
    AvatarTone(background: Color(0xFFFFE8E5), foreground: Color(0xFFB4232C)),
  ];

  static const List<AvatarTone> _darkAvatarTones = [
    AvatarTone(background: Color(0x2E2DD4BF), foreground: Color(0xFF5EEAD4)),
    AvatarTone(background: Color(0x2E60A5FA), foreground: Color(0xFF93C5FD)),
    AvatarTone(background: Color(0x2EFBBF24), foreground: Color(0xFFFCD34D)),
    AvatarTone(background: Color(0x33A78BFA), foreground: Color(0xFFD8CCFF)),
    AvatarTone(background: Color(0x2EFB7185), foreground: Color(0xFFFDA4AF)),
  ];

  /// Returns the exact Classic corner radius values for [profile].
  static ({
    double card,
    double button,
    double input,
    double badge,
    double hero,
    double modal,
    double inner,
    double brandMark,
  })
  classicRadiiFor(ClassicRadius profile) {
    return switch (profile) {
      ClassicRadius.crisp => (
        card: 8.0,
        button: 6.0,
        input: 6.0,
        badge: 6.0,
        hero: 8.0,
        modal: 10.0,
        inner: 6.0,
        brandMark: 6.0,
      ),
      ClassicRadius.soft => (
        card: 14.0,
        button: 12.0,
        input: 11.0,
        badge: 10.0,
        hero: 14.0,
        modal: 16.0,
        inner: 10.0,
        brandMark: 8.0,
      ),
      ClassicRadius.plush => (
        card: 20.0,
        button: 16.0,
        input: 15.0,
        badge: 12.0,
        hero: 20.0,
        modal: 22.0,
        inner: 14.0,
        brandMark: 10.0,
      ),
      ClassicRadius.pill => (
        card: 24.0,
        button: 999.0,
        input: 18.0,
        badge: 999.0,
        hero: 24.0,
        modal: 26.0,
        inner: 16.0,
        brandMark: 12.0,
      ),
    };
  }

  /// Resolves exact tokens for any `(variant, colorTheme, classicRadius)` tuple.
  static AppVisualTokens resolve(
    UiVariant variant,
    ColorThemeId colorTheme, {
    ClassicRadius classicRadius = ClassicRadius.soft,
  }) {
    final isSoft = variant == UiVariant.soft;
    final classic = classicRadiiFor(classicRadius);

    final cardRadius = isSoft ? 22.0 : classic.card;
    final buttonRadius = isSoft ? 16.0 : classic.button;
    final inputRadius = isSoft ? 16.0 : classic.input;
    final badgeRadius = isSoft ? 999.0 : classic.badge;
    final heroRadius = isSoft ? 26.0 : classic.hero;
    final modalRadius = isSoft ? 28.0 : classic.modal;
    final innerRadius = isSoft ? 12.0 : classic.inner;
    final brandMarkRadius = isSoft ? 11.0 : classic.brandMark;
    final borderWidth = isSoft ? 1.0 : 1.5;

    final resolved = switch (colorTheme) {
      ColorThemeId.sage => _buildSage(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
      ColorThemeId.cobalt => _buildCobalt(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
      ColorThemeId.terracotta => _buildTerracotta(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
      ColorThemeId.plum => _buildPlum(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
      ColorThemeId.sageDark => _buildSageDark(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
      ColorThemeId.midnight => _buildMidnight(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
      ColorThemeId.obsidian => _buildObsidian(
        variant: variant,
        isSoft: isSoft,
        cardRadius: cardRadius,
        buttonRadius: buttonRadius,
        inputRadius: inputRadius,
        badgeRadius: badgeRadius,
        heroRadius: heroRadius,
        modalRadius: modalRadius,
        borderWidth: borderWidth,
      ),
    };
    return resolved.copyWith(
      classicRadius: classicRadius,
      innerRadius: innerRadius,
      brandMarkRadius: brandMarkRadius,
    );
  }

  static AppVisualTokens _buildSage({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF14171A);
    const scBorder = Color(0x14122624);
    const scBorderStrong = Color(0x24122624);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.sage,
      brightness: Brightness.light,
      paper: isSoft ? const Color(0xFFF2F6F5) : const Color(0xFFF7F6F1),
      paperAlt: isSoft ? const Color(0xFFE5EEEC) : const Color(0xFFECEAE1),
      surface: const Color(0xFFFFFFFF),
      surfaceGlass: isSoft ? const Color(0xE6FFFFFF) : const Color(0xEBFFFFFF),
      surfaceHover: isSoft ? const Color(0xFFFAFDFC) : const Color(0xFFF9FAF9),
      inputBg: const Color(0xFFF4F8F7),
      ink: isSoft ? const Color(0xFF122624) : const Color(0xFF14171A),
      inkMuted: isSoft ? const Color(0xFF4B6360) : const Color(0xFF525860),
      onInk: const Color(0xFFFFFFFF),
      divider: isSoft ? scBorder : const Color(0x2414171A),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x3D0A7868),
      primary: isSoft ? const Color(0xFF0A7868) : const Color(0xFF0D6E66),
      onPrimary: const Color(0xFFFFFFFF),
      primarySoft: isSoft ? const Color(0xFFDFF5EE) : const Color(0xFFE0FAF1),
      primarySoftText: const Color(0xFF09685A),
      primaryMist: const Color(0xFFEEF8F5),
      accent: isSoft ? const Color(0xFFF6C967) : const Color(0xFF7CE8C5),
      onAccent: const Color(0xFF14171A),
      tealDeep: isSoft ? const Color(0xFF09685A) : const Color(0xFF0D6E66),
      ochre: isSoft ? const Color(0xFFF6C967) : const Color(0xFFFDE047),
      onOchre: const Color(0xFF14171A),
      ochreSoft: isSoft ? const Color(0xFFFEF6E4) : const Color(0xFFFEF9C3),
      warnText: const Color(0xFF78350F),
      warnIconBg: const Color(0xFFFDE6AF),
      warnBorder: const Color(0x38B45309),
      warnBar: const Color(0xFFD97706),
      coral: isSoft ? const Color(0xFFE5534B) : const Color(0xFFFF7A6B),
      onCoral: isSoft ? const Color(0xFFFFFFFF) : const Color(0xFF14171A),
      coralSoft: isSoft ? const Color(0xFFFFEFED) : const Color(0xFFFFE4E0),
      crimson: const Color(0xFFB91C1C),
      dangerIconBg: const Color(0xFFFADAD6),
      dangerBorder: const Color(0x2EB91C1C),
      skySoft: isSoft ? const Color(0xFFE2F0FF) : const Color(0xFFDCEEFF),
      skyText: const Color(0xFF1D548A),
      heroFrom: const Color(0xFF0A7868),
      heroTo: const Color(0xFF119380),
      heroText: const Color(0xFFFFFFFF),
      heroMuted: const Color(0xD6FFFFFF),
      heroCtaBg: const Color(0xFFFFFFFF),
      heroCtaText: const Color(0xFF086355),
      brandFrom: const Color(0xFF129482),
      brandTo: const Color(0xFF096B5D),
      brandDot: const Color(0xFFF8CF6B),
      classicBrandBg: const Color(0xFF7CE8C5),
      classicBrandInk: const Color(0xFF14171A),
      classicBrandDot: const Color(0xFFFDE047),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x0D0F3A34),
                blurRadius: 12,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x0A0F3A34),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x380A7868),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x1F0F3A34),
                blurRadius: 32,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      avatarTones: _lightAvatarTones,
    );
  }

  static AppVisualTokens _buildCobalt({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF101D32);
    const scBorder = Color(0x14101D32);
    const scBorderStrong = Color(0x24101D32);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.cobalt,
      brightness: Brightness.light,
      paper: isSoft ? const Color(0xFFF1F5FB) : const Color(0xFFF3F6FA),
      paperAlt: isSoft ? const Color(0xFFE3EBF7) : const Color(0xFFE4EBF5),
      surface: const Color(0xFFFFFFFF),
      surfaceGlass: const Color(0xEBFFFFFF),
      surfaceHover: const Color(0xFFF7FAFF),
      inputBg: const Color(0xFFF2F6FC),
      ink: const Color(0xFF101D32),
      inkMuted: const Color(0xFF475975),
      onInk: const Color(0xFFFFFFFF),
      divider: isSoft ? scBorder : const Color(0x24101D32),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x3D1D56B8),
      primary: isSoft ? const Color(0xFF1D56B8) : const Color(0xFF184EA8),
      onPrimary: const Color(0xFFFFFFFF),
      primarySoft: isSoft ? const Color(0xFFDFEBFF) : const Color(0xFFE1F0FF),
      primarySoftText: const Color(0xFF18489C),
      primaryMist: const Color(0xFFEDF4FF),
      accent: isSoft ? const Color(0xFF5BB5F5) : const Color(0xFF84C9FF),
      onAccent: const Color(0xFF0D1B30),
      tealDeep: const Color(0xFF184EA8),
      ochre: const Color(0xFFFDE047),
      onOchre: const Color(0xFF101D32),
      ochreSoft: const Color(0xFFFEF7D6),
      warnText: const Color(0xFF7C3B0A),
      warnIconBg: const Color(0xFFFDE6AA),
      warnBorder: const Color(0x38B45309),
      warnBar: const Color(0xFFD97706),
      coral: const Color(0xFFFF7A78),
      onCoral: const Color(0xFF101D32),
      coralSoft: const Color(0xFFFFE8EA),
      crimson: const Color(0xFFBE123C),
      dangerIconBg: const Color(0xFFFECDD3),
      dangerBorder: const Color(0x2EBE123C),
      skySoft: const Color(0xFFDFEBFF),
      skyText: const Color(0xFF1D4ED8),
      heroFrom: const Color(0xFF1B4EA8),
      heroTo: const Color(0xFF256CE1),
      heroText: const Color(0xFFFFFFFF),
      heroMuted: const Color(0xD6FFFFFF),
      heroCtaBg: const Color(0xFFFFFFFF),
      heroCtaText: const Color(0xFF18489C),
      brandFrom: const Color(0xFF256CE1),
      brandTo: const Color(0xFF1B4EA8),
      brandDot: const Color(0xFF7DD3FC),
      classicBrandBg: const Color(0xFF84C9FF),
      classicBrandInk: const Color(0xFF101D32),
      classicBrandDot: const Color(0xFFFDE047),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x0F143066),
                blurRadius: 12,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x0A143066),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x3D1B4EA8),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x24143066),
                blurRadius: 32,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      avatarTones: _lightAvatarTones,
    );
  }

  static AppVisualTokens _buildTerracotta({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF221612);
    const scBorder = Color(0x14221612);
    const scBorderStrong = Color(0x24221612);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.terracotta,
      brightness: Brightness.light,
      paper: isSoft ? const Color(0xFFFAF4F0) : const Color(0xFFFAF5EE),
      paperAlt: isSoft ? const Color(0xFFF1E6DF) : const Color(0xFFF0E6DB),
      surface: const Color(0xFFFFFFFF),
      surfaceGlass: const Color(0xEBFFFFFF),
      surfaceHover: const Color(0xFFFDFAF7),
      inputBg: const Color(0xFFF8F2EC),
      ink: const Color(0xFF221612),
      inkMuted: const Color(0xFF664F47),
      onInk: const Color(0xFFFFFFFF),
      divider: isSoft ? scBorder : const Color(0x24221612),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x3DBE442E),
      primary: isSoft ? const Color(0xFFBE442E) : const Color(0xFFA53723),
      onPrimary: const Color(0xFFFFFFFF),
      primarySoft: isSoft ? const Color(0xFFFCE8E1) : const Color(0xFFFDEBE2),
      primarySoftText: const Color(0xFF9D3421),
      primaryMist: const Color(0xFFFDF2EE),
      accent: isSoft ? const Color(0xFFF3B46F) : const Color(0xFFFFAE88),
      onAccent: const Color(0xFF221612),
      tealDeep: const Color(0xFFA53723),
      ochre: const Color(0xFFFACC15),
      onOchre: const Color(0xFF221612),
      ochreSoft: const Color(0xFFFEF5D7),
      warnText: const Color(0xFF85420C),
      warnIconBg: const Color(0xFFFDE3A4),
      warnBorder: const Color(0x38B45309),
      warnBar: const Color(0xFFC96A16),
      coral: const Color(0xFFF87171),
      onCoral: const Color(0xFF221612),
      coralSoft: const Color(0xFFFEE6E6),
      crimson: const Color(0xFFB41825),
      dangerIconBg: const Color(0xFFFBC9CC),
      dangerBorder: const Color(0x2EB41825),
      skySoft: const Color(0xFFE3F0F7),
      skyText: const Color(0xFF1C5B78),
      heroFrom: const Color(0xFFB43C27),
      heroTo: const Color(0xFFD95D41),
      heroText: const Color(0xFFFFFFFF),
      heroMuted: const Color(0xD6FFFFFF),
      heroCtaBg: const Color(0xFFFFFFFF),
      heroCtaText: const Color(0xFF9D3421),
      brandFrom: const Color(0xFFD95D41),
      brandTo: const Color(0xFFB43C27),
      brandDot: const Color(0xFFFDE07A),
      classicBrandBg: const Color(0xFFFFAE88),
      classicBrandInk: const Color(0xFF221612),
      classicBrandDot: const Color(0xFFFDE047),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x0F602616),
                blurRadius: 12,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x0A602616),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x3DB43C27),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x21602616),
                blurRadius: 32,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      avatarTones: _lightAvatarTones,
    );
  }

  static AppVisualTokens _buildPlum({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF1A1528);
    const scBorder = Color(0x141A1528);
    const scBorderStrong = Color(0x241A1528);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.plum,
      brightness: Brightness.light,
      paper: isSoft ? const Color(0xFFF5F3FA) : const Color(0xFFF6F4FA),
      paperAlt: isSoft ? const Color(0xFFE8E3F5) : const Color(0xFFEAE5F5),
      surface: const Color(0xFFFFFFFF),
      surfaceGlass: const Color(0xEBFFFFFF),
      surfaceHover: const Color(0xFFFAF8FE),
      inputBg: const Color(0xFFF5F2FB),
      ink: const Color(0xFF1A1528),
      inkMuted: const Color(0xFF564E70),
      onInk: const Color(0xFFFFFFFF),
      divider: isSoft ? scBorder : const Color(0x241A1528),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x3D5B3FD1),
      primary: isSoft ? const Color(0xFF5B3FD1) : const Color(0xFF5335C2),
      onPrimary: const Color(0xFFFFFFFF),
      primarySoft: isSoft ? const Color(0xFFECE7FE) : const Color(0xFFEDE9FE),
      primarySoftText: const Color(0xFF4C32B5),
      primaryMist: const Color(0xFFF4F1FE),
      accent: const Color(0xFFC4B5FD),
      onAccent: const Color(0xFF1A1528),
      tealDeep: const Color(0xFF5335C2),
      ochre: const Color(0xFFFDE047),
      onOchre: const Color(0xFF1A1528),
      ochreSoft: const Color(0xFFFEF6D8),
      warnText: const Color(0xFF82400C),
      warnIconBg: const Color(0xFFFDE5A7),
      warnBorder: const Color(0x38B45309),
      warnBar: const Color(0xFFD97706),
      coral: const Color(0xFFFB7185),
      onCoral: const Color(0xFF1A1528),
      coralSoft: const Color(0xFFFFE8EE),
      crimson: const Color(0xFFBE123C),
      dangerIconBg: const Color(0xFFFECDD6),
      dangerBorder: const Color(0x2EBE123C),
      skySoft: const Color(0xFFE3EEFF),
      skyText: const Color(0xFF1F4F99),
      heroFrom: const Color(0xFF5336C4),
      heroTo: const Color(0xFF7354E8),
      heroText: const Color(0xFFFFFFFF),
      heroMuted: const Color(0xD6FFFFFF),
      heroCtaBg: const Color(0xFFFFFFFF),
      heroCtaText: const Color(0xFF4B31B8),
      brandFrom: const Color(0xFF7354E8),
      brandTo: const Color(0xFF5336C4),
      brandDot: const Color(0xFFFCD34D),
      classicBrandBg: const Color(0xFFC4B5FD),
      classicBrandInk: const Color(0xFF1A1528),
      classicBrandDot: const Color(0xFFFDE047),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x0F301E6C),
                blurRadius: 12,
                offset: Offset(0, 2),
              ),
              BoxShadow(
                color: Color(0x0A301E6C),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x3D5336C4),
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x24301E6C),
                blurRadius: 32,
                offset: Offset(0, 12),
              ),
            ]
          : const [],
      avatarTones: _lightAvatarTones,
    );
  }

  static AppVisualTokens _buildSageDark({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF4E6656);
    const scBorder = Color(0x17EBF2EC);
    const scBorderStrong = Color(0x29EBF2EC);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.sageDark,
      brightness: Brightness.dark,
      paper: isSoft ? const Color(0xFF0E1410) : const Color(0xFF0F1511),
      paperAlt: const Color(0xFF162019),
      surface: isSoft ? const Color(0xFF17221B) : const Color(0xFF18231C),
      surfaceGlass: isSoft ? const Color(0xE6141F18) : const Color(0xE616211A),
      surfaceHover: isSoft ? const Color(0xFF1F2D24) : const Color(0xFF202E25),
      inputBg: const Color(0xFF121A15),
      ink: const Color(0xFFEBF2EC),
      inkMuted: const Color(0xFF98AB9D),
      onInk: const Color(0xFF0C140F),
      divider: isSoft ? scBorder : const Color(0x1AEBF2EC),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x5C7AC493),
      primary: isSoft ? const Color(0xFF7AC493) : const Color(0xFF9ED8B0),
      onPrimary: isSoft ? const Color(0xFF091E12) : const Color(0xFF0B1F13),
      primarySoft: const Color(0x267AC493),
      primarySoftText: const Color(0xFF9FDCB3),
      primaryMist: const Color(0x1A7AC493),
      accent: const Color(0xFFEFC45A),
      onAccent: const Color(0xFF1C1504),
      tealDeep: const Color(0xFF9ED8B0),
      ochre: const Color(0xFFF2C94C),
      onOchre: const Color(0xFF1C1504),
      ochreSoft: const Color(0x24EFC45A),
      warnText: const Color(0xFFF7D97E),
      warnIconBg: const Color(0x33EFC45A),
      warnBorder: const Color(0x42F7D97E),
      warnBar: const Color(0xFFE6B84C),
      coral: const Color(0xFFF38B82),
      onCoral: const Color(0xFF260908),
      coralSoft: const Color(0x24F38B82),
      crimson: const Color(0xFFFBA69F),
      dangerIconBg: const Color(0x38F38B82),
      dangerBorder: const Color(0x42FBA69F),
      skySoft: const Color(0x266EBDEB),
      skyText: const Color(0xFF93D5FA),
      heroFrom: const Color(0xFF1B4332),
      heroTo: const Color(0xFF2A5F46),
      heroText: const Color(0xFFF1F8F3),
      heroMuted: const Color(0xCCF1F8F3),
      heroCtaBg: const Color(0xFF101B14),
      heroCtaText: const Color(0xFF9FDCB3),
      brandFrom: const Color(0xFF3B855D),
      brandTo: const Color(0xFF205239),
      brandDot: const Color(0xFFEFC45A),
      classicBrandBg: const Color(0xFF9ED8B0),
      classicBrandInk: const Color(0xFF0B1F13),
      classicBrandDot: const Color(0xFFF2C94C),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x57000000),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x6B000000),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x8A000000),
                blurRadius: 44,
                offset: Offset(0, 18),
              ),
            ]
          : const [],
      avatarTones: _darkAvatarTones,
    );
  }

  static AppVisualTokens _buildMidnight({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF4C6269);
    const scBorder = Color(0x17EAF3F2);
    const scBorderStrong = Color(0x29EAF3F2);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.midnight,
      brightness: Brightness.dark,
      paper: isSoft ? const Color(0xFF0A1215) : const Color(0xFF0C1417),
      paperAlt: isSoft ? const Color(0xFF121F24) : const Color(0xFF131F24),
      surface: isSoft ? const Color(0xFF142228) : const Color(0xFF162329),
      surfaceGlass: isSoft ? const Color(0xE6111E23) : const Color(0xE6121F24),
      surfaceHover: isSoft ? const Color(0xFF1A2C33) : const Color(0xFF1C2C33),
      inputBg: isSoft ? const Color(0xFF0F1A1F) : const Color(0xFF0F191D),
      ink: const Color(0xFFEAF3F2),
      inkMuted: const Color(0xFF98B0B0),
      onInk: const Color(0xFF081214),
      divider: isSoft ? scBorder : const Color(0x1AEAF3F2),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x5C2DD4BF),
      primary: isSoft ? const Color(0xFF2DD4BF) : const Color(0xFF5EEAD4),
      onPrimary: isSoft ? const Color(0xFF05201D) : const Color(0xFF06211E),
      primarySoft: const Color(0x262DD4BF),
      primarySoftText: const Color(0xFF5EEAD4),
      primaryMist: const Color(0x1A2DD4BF),
      accent: const Color(0xFFF59E0B),
      onAccent: const Color(0xFF1A1404),
      tealDeep: const Color(0xFF5EEAD4),
      ochre: const Color(0xFFF5C84C),
      onOchre: const Color(0xFF1A1404),
      ochreSoft: const Color(0x24F59E0B),
      warnText: const Color(0xFFFCD34D),
      warnIconBg: const Color(0x38F59E0B),
      warnBorder: const Color(0x42FBBF24),
      warnBar: const Color(0xFFF59E0B),
      coral: const Color(0xFFFB7185),
      onCoral: const Color(0xFF26060B),
      coralSoft: const Color(0x24F43F5E),
      crimson: const Color(0xFFFDA4AF),
      dangerIconBg: const Color(0x38F43F5E),
      dangerBorder: const Color(0x42FB7185),
      skySoft: const Color(0x2638BDF8),
      skyText: const Color(0xFF7DD3FC),
      heroFrom: const Color(0xFF0D4B46),
      heroTo: const Color(0xFF136860),
      heroText: const Color(0xFFF0FDFA),
      heroMuted: const Color(0xCCF0FDFA),
      heroCtaBg: const Color(0xFF0C191D),
      heroCtaText: const Color(0xFF5EEAD4),
      brandFrom: const Color(0xFF149E8D),
      brandTo: const Color(0xFF0C6B60),
      brandDot: const Color(0xFFFBBF24),
      classicBrandBg: const Color(0xFF5EEAD4),
      classicBrandInk: const Color(0xFF071917),
      classicBrandDot: const Color(0xFFF5C84C),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x57000000),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x6B000000),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x8A000000),
                blurRadius: 44,
                offset: Offset(0, 18),
              ),
            ]
          : const [],
      avatarTones: _darkAvatarTones,
    );
  }

  static AppVisualTokens _buildObsidian({
    required UiVariant variant,
    required bool isSoft,
    required double cardRadius,
    required double buttonRadius,
    required double inputRadius,
    required double badgeRadius,
    required double heroRadius,
    required double modalRadius,
    required double borderWidth,
  }) {
    const borderClassic = Color(0xFF5C537D);
    const scBorder = Color(0x17F1EEFB);
    const scBorderStrong = Color(0x2BF1EEFB);

    return AppVisualTokens(
      variant: variant,
      colorTheme: ColorThemeId.obsidian,
      brightness: Brightness.dark,
      paper: isSoft ? const Color(0xFF0F0D19) : const Color(0xFF100E1B),
      paperAlt: isSoft ? const Color(0xFF181428) : const Color(0xFF181528),
      surface: isSoft ? const Color(0xFF1B172D) : const Color(0xFF1B182D),
      surfaceGlass: isSoft ? const Color(0xE6181429) : const Color(0xE6181529),
      surfaceHover: isSoft ? const Color(0xFF241F3B) : const Color(0xFF231F39),
      inputBg: isSoft ? const Color(0xFF131021) : const Color(0xFF141122),
      ink: const Color(0xFFF1EEFB),
      inkMuted: const Color(0xFFA89FC2),
      onInk: const Color(0xFF0F0C1A),
      divider: isSoft ? scBorder : const Color(0x1CF1EEFB),
      borderColor: isSoft ? scBorder : borderClassic,
      borderStrong: isSoft ? scBorderStrong : borderClassic,
      borderWidth: borderWidth,
      ringColor: const Color(0x5CA78BFA),
      primary: isSoft ? const Color(0xFFA78BFA) : const Color(0xFFC4B5FD),
      onPrimary: isSoft ? const Color(0xFF170F2E) : const Color(0xFF16102B),
      primarySoft: const Color(0x29A78BFA),
      primarySoftText: const Color(0xFFD8CCFF),
      primaryMist: const Color(0x1AA78BFA),
      accent: const Color(0xFFFBBF24),
      onAccent: const Color(0xFF1F1603),
      tealDeep: const Color(0xFFC4B5FD),
      ochre: const Color(0xFFFBBF24),
      onOchre: const Color(0xFF1F1603),
      ochreSoft: const Color(0x24FBBF24),
      warnText: const Color(0xFFFDE68A),
      warnIconBg: const Color(0x38FBBF24),
      warnBorder: const Color(0x42FBBF24),
      warnBar: const Color(0xFFFBBF24),
      coral: const Color(0xFFFB7185),
      onCoral: const Color(0xFF26060B),
      coralSoft: const Color(0x24FB7185),
      crimson: const Color(0xFFFDA4AF),
      dangerIconBg: const Color(0x38FB7185),
      dangerBorder: const Color(0x42FB7185),
      skySoft: const Color(0x2960A5FA),
      skyText: const Color(0xFF93C5FD),
      heroFrom: const Color(0xFF3B2878),
      heroTo: const Color(0xFF5638AD),
      heroText: const Color(0xFFF7F4FF),
      heroMuted: const Color(0xCCF7F4FF),
      heroCtaBg: const Color(0xFF131022),
      heroCtaText: const Color(0xFFD8CCFF),
      brandFrom: const Color(0xFF7C5CE6),
      brandTo: const Color(0xFF4E32A8),
      brandDot: const Color(0xFFFBBF24),
      classicBrandBg: const Color(0xFFC4B5FD),
      classicBrandInk: const Color(0xFF16102B),
      classicBrandDot: const Color(0xFFFBBF24),
      cardRadius: cardRadius,
      buttonRadius: buttonRadius,
      inputRadius: inputRadius,
      badgeRadius: badgeRadius,
      heroRadius: heroRadius,
      modalRadius: modalRadius,
      cardShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x5C000000),
                blurRadius: 18,
                offset: Offset(0, 4),
              ),
            ]
          : const [],
      heroShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x70000000),
                blurRadius: 32,
                offset: Offset(0, 14),
              ),
            ]
          : const [],
      floatShadows: isSoft
          ? const [
              BoxShadow(
                color: Color(0x8F000000),
                blurRadius: 44,
                offset: Offset(0, 18),
              ),
            ]
          : const [],
      avatarTones: _darkAvatarTones,
    );
  }

  @override
  AppVisualTokens copyWith({
    UiVariant? variant,
    ColorThemeId? colorTheme,
    Brightness? brightness,
    Color? paper,
    Color? paperAlt,
    Color? surface,
    Color? surfaceGlass,
    Color? surfaceHover,
    Color? inputBg,
    Color? ink,
    Color? inkMuted,
    Color? onInk,
    Color? divider,
    Color? borderColor,
    Color? borderStrong,
    double? borderWidth,
    Color? ringColor,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? primarySoftText,
    Color? primaryMist,
    Color? accent,
    Color? onAccent,
    Color? tealDeep,
    Color? ochre,
    Color? onOchre,
    Color? ochreSoft,
    Color? warnText,
    Color? warnIconBg,
    Color? warnBorder,
    Color? warnBar,
    Color? coral,
    Color? onCoral,
    Color? coralSoft,
    Color? crimson,
    Color? dangerIconBg,
    Color? dangerBorder,
    Color? skySoft,
    Color? skyText,
    Color? heroFrom,
    Color? heroTo,
    Color? heroText,
    Color? heroMuted,
    Color? heroCtaBg,
    Color? heroCtaText,
    Color? brandFrom,
    Color? brandTo,
    Color? brandDot,
    Color? classicBrandBg,
    Color? classicBrandInk,
    Color? classicBrandDot,
    double? cardRadius,
    double? buttonRadius,
    double? inputRadius,
    double? badgeRadius,
    double? heroRadius,
    double? modalRadius,
    ClassicRadius? classicRadius,
    double? innerRadius,
    double? brandMarkRadius,
    List<BoxShadow>? cardShadows,
    List<BoxShadow>? heroShadows,
    List<BoxShadow>? floatShadows,
    List<AvatarTone>? avatarTones,
  }) {
    return AppVisualTokens(
      variant: variant ?? this.variant,
      colorTheme: colorTheme ?? this.colorTheme,
      brightness: brightness ?? this.brightness,
      paper: paper ?? this.paper,
      paperAlt: paperAlt ?? this.paperAlt,
      surface: surface ?? this.surface,
      surfaceGlass: surfaceGlass ?? this.surfaceGlass,
      surfaceHover: surfaceHover ?? this.surfaceHover,
      inputBg: inputBg ?? this.inputBg,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      onInk: onInk ?? this.onInk,
      divider: divider ?? this.divider,
      borderColor: borderColor ?? this.borderColor,
      borderStrong: borderStrong ?? this.borderStrong,
      borderWidth: borderWidth ?? this.borderWidth,
      ringColor: ringColor ?? this.ringColor,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      primarySoftText: primarySoftText ?? this.primarySoftText,
      primaryMist: primaryMist ?? this.primaryMist,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      tealDeep: tealDeep ?? this.tealDeep,
      ochre: ochre ?? this.ochre,
      onOchre: onOchre ?? this.onOchre,
      ochreSoft: ochreSoft ?? this.ochreSoft,
      warnText: warnText ?? this.warnText,
      warnIconBg: warnIconBg ?? this.warnIconBg,
      warnBorder: warnBorder ?? this.warnBorder,
      warnBar: warnBar ?? this.warnBar,
      coral: coral ?? this.coral,
      onCoral: onCoral ?? this.onCoral,
      coralSoft: coralSoft ?? this.coralSoft,
      crimson: crimson ?? this.crimson,
      dangerIconBg: dangerIconBg ?? this.dangerIconBg,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      skySoft: skySoft ?? this.skySoft,
      skyText: skyText ?? this.skyText,
      heroFrom: heroFrom ?? this.heroFrom,
      heroTo: heroTo ?? this.heroTo,
      heroText: heroText ?? this.heroText,
      heroMuted: heroMuted ?? this.heroMuted,
      heroCtaBg: heroCtaBg ?? this.heroCtaBg,
      heroCtaText: heroCtaText ?? this.heroCtaText,
      brandFrom: brandFrom ?? this.brandFrom,
      brandTo: brandTo ?? this.brandTo,
      brandDot: brandDot ?? this.brandDot,
      classicBrandBg: classicBrandBg ?? this.classicBrandBg,
      classicBrandInk: classicBrandInk ?? this.classicBrandInk,
      classicBrandDot: classicBrandDot ?? this.classicBrandDot,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      inputRadius: inputRadius ?? this.inputRadius,
      badgeRadius: badgeRadius ?? this.badgeRadius,
      heroRadius: heroRadius ?? this.heroRadius,
      modalRadius: modalRadius ?? this.modalRadius,
      classicRadius: classicRadius ?? this.classicRadius,
      innerRadius: innerRadius ?? this.innerRadius,
      brandMarkRadius: brandMarkRadius ?? this.brandMarkRadius,
      cardShadows: cardShadows ?? this.cardShadows,
      heroShadows: heroShadows ?? this.heroShadows,
      floatShadows: floatShadows ?? this.floatShadows,
      avatarTones: avatarTones ?? this.avatarTones,
    );
  }

  @override
  AppVisualTokens lerp(ThemeExtension<AppVisualTokens>? other, double t) {
    if (other is! AppVisualTokens) return this;
    return AppVisualTokens(
      variant: t < 0.5 ? variant : other.variant,
      colorTheme: t < 0.5 ? colorTheme : other.colorTheme,
      brightness: t < 0.5 ? brightness : other.brightness,
      paper: Color.lerp(paper, other.paper, t) ?? paper,
      paperAlt: Color.lerp(paperAlt, other.paperAlt, t) ?? paperAlt,
      surface: Color.lerp(surface, other.surface, t) ?? surface,
      surfaceGlass:
          Color.lerp(surfaceGlass, other.surfaceGlass, t) ?? surfaceGlass,
      surfaceHover:
          Color.lerp(surfaceHover, other.surfaceHover, t) ?? surfaceHover,
      inputBg: Color.lerp(inputBg, other.inputBg, t) ?? inputBg,
      ink: Color.lerp(ink, other.ink, t) ?? ink,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t) ?? inkMuted,
      onInk: Color.lerp(onInk, other.onInk, t) ?? onInk,
      divider: Color.lerp(divider, other.divider, t) ?? divider,
      borderColor: Color.lerp(borderColor, other.borderColor, t) ?? borderColor,
      borderStrong:
          Color.lerp(borderStrong, other.borderStrong, t) ?? borderStrong,
      borderWidth: lerpDouble(borderWidth, other.borderWidth, t) ?? borderWidth,
      ringColor: Color.lerp(ringColor, other.ringColor, t) ?? ringColor,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t) ?? onPrimary,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t) ?? primarySoft,
      primarySoftText:
          Color.lerp(primarySoftText, other.primarySoftText, t) ??
          primarySoftText,
      primaryMist: Color.lerp(primaryMist, other.primaryMist, t) ?? primaryMist,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      tealDeep: Color.lerp(tealDeep, other.tealDeep, t) ?? tealDeep,
      ochre: Color.lerp(ochre, other.ochre, t) ?? ochre,
      onOchre: Color.lerp(onOchre, other.onOchre, t) ?? onOchre,
      ochreSoft: Color.lerp(ochreSoft, other.ochreSoft, t) ?? ochreSoft,
      warnText: Color.lerp(warnText, other.warnText, t) ?? warnText,
      warnIconBg: Color.lerp(warnIconBg, other.warnIconBg, t) ?? warnIconBg,
      warnBorder: Color.lerp(warnBorder, other.warnBorder, t) ?? warnBorder,
      warnBar: Color.lerp(warnBar, other.warnBar, t) ?? warnBar,
      coral: Color.lerp(coral, other.coral, t) ?? coral,
      onCoral: Color.lerp(onCoral, other.onCoral, t) ?? onCoral,
      coralSoft: Color.lerp(coralSoft, other.coralSoft, t) ?? coralSoft,
      crimson: Color.lerp(crimson, other.crimson, t) ?? crimson,
      dangerIconBg:
          Color.lerp(dangerIconBg, other.dangerIconBg, t) ?? dangerIconBg,
      dangerBorder:
          Color.lerp(dangerBorder, other.dangerBorder, t) ?? dangerBorder,
      skySoft: Color.lerp(skySoft, other.skySoft, t) ?? skySoft,
      skyText: Color.lerp(skyText, other.skyText, t) ?? skyText,
      heroFrom: Color.lerp(heroFrom, other.heroFrom, t) ?? heroFrom,
      heroTo: Color.lerp(heroTo, other.heroTo, t) ?? heroTo,
      heroText: Color.lerp(heroText, other.heroText, t) ?? heroText,
      heroMuted: Color.lerp(heroMuted, other.heroMuted, t) ?? heroMuted,
      heroCtaBg: Color.lerp(heroCtaBg, other.heroCtaBg, t) ?? heroCtaBg,
      heroCtaText: Color.lerp(heroCtaText, other.heroCtaText, t) ?? heroCtaText,
      brandFrom: Color.lerp(brandFrom, other.brandFrom, t) ?? brandFrom,
      brandTo: Color.lerp(brandTo, other.brandTo, t) ?? brandTo,
      brandDot: Color.lerp(brandDot, other.brandDot, t) ?? brandDot,
      classicBrandBg:
          Color.lerp(classicBrandBg, other.classicBrandBg, t) ?? classicBrandBg,
      classicBrandInk:
          Color.lerp(classicBrandInk, other.classicBrandInk, t) ??
          classicBrandInk,
      classicBrandDot:
          Color.lerp(classicBrandDot, other.classicBrandDot, t) ??
          classicBrandDot,
      cardRadius: lerpDouble(cardRadius, other.cardRadius, t) ?? cardRadius,
      buttonRadius:
          lerpDouble(buttonRadius, other.buttonRadius, t) ?? buttonRadius,
      inputRadius: lerpDouble(inputRadius, other.inputRadius, t) ?? inputRadius,
      badgeRadius: lerpDouble(badgeRadius, other.badgeRadius, t) ?? badgeRadius,
      heroRadius: lerpDouble(heroRadius, other.heroRadius, t) ?? heroRadius,
      modalRadius: lerpDouble(modalRadius, other.modalRadius, t) ?? modalRadius,
      classicRadius: t < 0.5 ? classicRadius : other.classicRadius,
      innerRadius: lerpDouble(innerRadius, other.innerRadius, t) ?? innerRadius,
      brandMarkRadius:
          lerpDouble(brandMarkRadius, other.brandMarkRadius, t) ??
          brandMarkRadius,
      cardShadows: t < 0.5 ? cardShadows : other.cardShadows,
      heroShadows: t < 0.5 ? heroShadows : other.heroShadows,
      floatShadows: t < 0.5 ? floatShadows : other.floatShadows,
      avatarTones: t < 0.5 ? avatarTones : other.avatarTones,
    );
  }
}

/// Convenient [BuildContext] getter for [AppVisualTokens].
extension AppVisualTokensExtension on BuildContext {
  AppVisualTokens get visualTokens {
    return Theme.of(this).extension<AppVisualTokens>() ??
        AppVisualTokens.resolve(UiVariant.soft, ColorThemeId.sage);
  }
}
