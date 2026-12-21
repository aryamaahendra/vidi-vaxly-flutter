import 'dart:ui';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import 'app_appearance.dart';

/// Foreground/background pair for deterministic initials avatars.
@immutable
class AvatarTone {
  const AvatarTone({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Complete visual design tokens for Classic UI Style with Plush corner radius.
///
/// Supports Sage Botanical (light) and Obsidian Violet (dark).
@immutable
class AppVisualTokens extends ThemeExtension<AppVisualTokens> {
  const AppVisualTokens({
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
    required this.classicBrandBg,
    required this.classicBrandInk,
    required this.classicBrandDot,
    this.cardRadius = 20.0,
    this.buttonRadius = 16.0,
    this.inputRadius = 15.0,
    this.badgeRadius = 10.0,
    this.heroRadius = 20.0,
    this.modalRadius = 22.0,
    this.innerRadius = 12.0,
    this.brandMarkRadius = 12.0,
    this.cameraSurface = const Color(0xFF14171A),
    required this.avatarTones,
  });

  final ColorThemeId colorTheme;
  final Brightness brightness;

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

  final Color classicBrandBg;
  final Color classicBrandInk;
  final Color classicBrandDot;

  // Plush Geometry
  final double cardRadius;
  final double buttonRadius;
  final double inputRadius;
  final double badgeRadius;
  final double heroRadius;
  final double modalRadius;
  final double innerRadius;
  final double brandMarkRadius;
  final Color cameraSurface;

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

  /// Resolves Classic + Plush tokens for [colorTheme].
  static AppVisualTokens resolve(ColorThemeId colorTheme) {
    return switch (colorTheme) {
      ColorThemeId.sage => _sage,
      ColorThemeId.obsidian => _obsidian,
    };
  }

  static const AppVisualTokens _sage = AppVisualTokens(
    colorTheme: ColorThemeId.sage,
    brightness: Brightness.light,
    paper: Color(0xFFF7F6F1),
    paperAlt: Color(0xFFECEAE1),
    surface: Color(0xFFFFFFFF),
    surfaceGlass: Color(0xEBFFFFFF),
    surfaceHover: Color(0xFFF9FAF9),
    inputBg: Color(0xFFF4F8F7),
    ink: Color(0xFF14171A),
    inkMuted: Color(0xFF525860),
    onInk: Color(0xFFFFFFFF),
    divider: Color(0x2414171A),
    borderColor: Color(0xFF14171A),
    borderStrong: Color(0xFF14171A),
    borderWidth: 1.5,
    ringColor: Color(0x3D0D6E66),
    primary: Color(0xFF7CE8C5),
    onPrimary: Color(0xFF14171A),
    primarySoft: Color(0xFFE0FAF1),
    primarySoftText: Color(0xFF09685A),
    primaryMist: Color(0xFFEEF8F5),
    accent: Color(0xFFFDE047),
    onAccent: Color(0xFF14171A),
    tealDeep: Color(0xFF0D6E66),
    ochre: Color(0xFFFDE047),
    onOchre: Color(0xFF14171A),
    ochreSoft: Color(0xFFFEF9C3),
    warnText: Color(0xFF78350F),
    warnIconBg: Color(0xFFFDE6AF),
    warnBorder: Color(0x38B45309),
    warnBar: Color(0xFFD97706),
    coral: Color(0xFFFF7A6B),
    onCoral: Color(0xFF14171A),
    coralSoft: Color(0xFFFFE4E0),
    crimson: Color(0xFFB91C1C),
    dangerIconBg: Color(0xFFFADAD6),
    dangerBorder: Color(0x2EB91C1C),
    skySoft: Color(0xFFDCEEFF),
    skyText: Color(0xFF1D548A),
    heroFrom: Color(0xFF0A7868),
    heroTo: Color(0xFF119380),
    heroText: Color(0xFFFFFFFF),
    heroMuted: Color(0xD6FFFFFF),
    heroCtaBg: Color(0xFFFFFFFF),
    heroCtaText: Color(0xFF086355),
    classicBrandBg: Color(0xFF7CE8C5),
    classicBrandInk: Color(0xFF14171A),
    classicBrandDot: Color(0xFFFDE047),
    avatarTones: _lightAvatarTones,
  );

  static const AppVisualTokens _obsidian = AppVisualTokens(
    colorTheme: ColorThemeId.obsidian,
    brightness: Brightness.dark,
    paper: Color(0xFF100E1B),
    paperAlt: Color(0xFF181528),
    surface: Color(0xFF1B182D),
    surfaceGlass: Color(0xE6181529),
    surfaceHover: Color(0xFF231F39),
    inputBg: Color(0xFF141122),
    ink: Color(0xFFF1EEFB),
    inkMuted: Color(0xFFA89FC2),
    onInk: Color(0xFF0F0C1A),
    divider: Color(0x1CF1EEFB),
    borderColor: Color(0xFF5C537D),
    borderStrong: Color(0xFF5C537D),
    borderWidth: 1.5,
    ringColor: Color(0x5CA78BFA),
    primary: Color(0xFFC4B5FD),
    onPrimary: Color(0xFF16102B),
    primarySoft: Color(0x29A78BFA),
    primarySoftText: Color(0xFFD8CCFF),
    primaryMist: Color(0x1AA78BFA),
    accent: Color(0xFFFBBF24),
    onAccent: Color(0xFF1F1603),
    tealDeep: Color(0xFFC4B5FD),
    ochre: Color(0xFFFBBF24),
    onOchre: Color(0xFF1F1603),
    ochreSoft: Color(0x24FBBF24),
    warnText: Color(0xFFFDE68A),
    warnIconBg: Color(0x38FBBF24),
    warnBorder: Color(0x42FBBF24),
    warnBar: Color(0xFFFBBF24),
    coral: Color(0xFFFB7185),
    onCoral: Color(0xFF26060B),
    coralSoft: Color(0x24FB7185),
    crimson: Color(0xFFFDA4AF),
    dangerIconBg: Color(0x38FB7185),
    dangerBorder: Color(0x42FB7185),
    skySoft: Color(0x2960A5FA),
    skyText: Color(0xFF93C5FD),
    heroFrom: Color(0xFF3B2878),
    heroTo: Color(0xFF5638AD),
    heroText: Color(0xFFF7F4FF),
    heroMuted: Color(0xCCF7F4FF),
    heroCtaBg: Color(0xFF131022),
    heroCtaText: Color(0xFFD8CCFF),
    classicBrandBg: Color(0xFFC4B5FD),
    classicBrandInk: Color(0xFF16102B),
    classicBrandDot: Color(0xFFFBBF24),
    avatarTones: _darkAvatarTones,
  );

  @override
  AppVisualTokens copyWith({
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
    Color? classicBrandBg,
    Color? classicBrandInk,
    Color? classicBrandDot,
    double? cardRadius,
    double? buttonRadius,
    double? inputRadius,
    double? badgeRadius,
    double? heroRadius,
    double? modalRadius,
    double? innerRadius,
    double? brandMarkRadius,
    Color? cameraSurface,
    List<AvatarTone>? avatarTones,
  }) {
    return AppVisualTokens(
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
      classicBrandBg: classicBrandBg ?? this.classicBrandBg,
      classicBrandInk: classicBrandInk ?? this.classicBrandInk,
      classicBrandDot: classicBrandDot ?? this.classicBrandDot,
      cardRadius: cardRadius ?? this.cardRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      inputRadius: inputRadius ?? this.inputRadius,
      badgeRadius: badgeRadius ?? this.badgeRadius,
      heroRadius: heroRadius ?? this.heroRadius,
      modalRadius: modalRadius ?? this.modalRadius,
      innerRadius: innerRadius ?? this.innerRadius,
      brandMarkRadius: brandMarkRadius ?? this.brandMarkRadius,
      cameraSurface: cameraSurface ?? this.cameraSurface,
      avatarTones: avatarTones ?? this.avatarTones,
    );
  }

  @override
  AppVisualTokens lerp(ThemeExtension<AppVisualTokens>? other, double t) {
    if (other is! AppVisualTokens) return this;
    return AppVisualTokens(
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
      innerRadius: lerpDouble(innerRadius, other.innerRadius, t) ?? innerRadius,
      brandMarkRadius:
          lerpDouble(brandMarkRadius, other.brandMarkRadius, t) ??
          brandMarkRadius,
      cameraSurface:
          Color.lerp(cameraSurface, other.cameraSurface, t) ?? cameraSurface,
      avatarTones: t < 0.5 ? avatarTones : other.avatarTones,
    );
  }
}

/// Convenient [BuildContext] getter for [AppVisualTokens].
extension AppVisualTokensExtension on BuildContext {
  AppVisualTokens get visualTokens => theme.extension<AppVisualTokens>();
}
