import 'package:flutter/material.dart';

/// Supported interface style variants.
enum UiVariant {
  soft(
    label: 'Soft Care',
    shortName: 'Soft',
    subtitle: 'Rounded calm surfaces & gentle depth',
  ),
  classic(
    label: 'Classic',
    shortName: 'Classic',
    subtitle: 'Crisp editorial borders & flat paper',
  );

  const UiVariant({
    required this.label,
    required this.shortName,
    required this.subtitle,
  });

  final String label;
  final String shortName;
  final String subtitle;
}

/// Progressive corner radius profiles for Classic UI Style.
enum ClassicRadius {
  crisp(label: 'Crisp', subtitle: '8px sharp editorial', cardPx: 8),
  soft(label: 'Soft', subtitle: '14px balanced rounded', cardPx: 14),
  plush(label: 'Plush', subtitle: '20px cushioned', cardPx: 20),
  pill(label: 'Pill', subtitle: '24px + capsule controls', cardPx: 24);

  const ClassicRadius({
    required this.label,
    required this.subtitle,
    required this.cardPx,
  });

  final String label;
  final String subtitle;
  final int cardPx;
}

/// Curated clinical color palettes (4 light + 3 dark).
enum ColorThemeId {
  sage,
  cobalt,
  terracotta,
  plum,
  sageDark,
  midnight,
  obsidian,
}

/// Metadata and preview swatches for each color theme.
@immutable
class ColorThemeMeta {
  const ColorThemeMeta({
    required this.id,
    required this.name,
    required this.shortName,
    required this.brightness,
    required this.description,
    required this.softSwatches,
    required this.classicSwatches,
  });

  final ColorThemeId id;
  final String name;
  final String shortName;
  final Brightness brightness;
  final String description;

  /// Preview swatches for Soft Care: [canvas, primary, accent].
  final List<Color> softSwatches;

  /// Preview swatches for Classic: [canvas, primary, accent].
  final List<Color> classicSwatches;

  bool get isDark => brightness == Brightness.dark;

  List<Color> swatchesFor(UiVariant variant) =>
      variant == UiVariant.soft ? softSwatches : classicSwatches;
}

/// All 7 curated color themes matching the Vidi-Vaxly Clinical design system.
const List<ColorThemeMeta> kColorThemes = [
  ColorThemeMeta(
    id: ColorThemeId.sage,
    name: 'Sage Botanical',
    shortName: 'Sage',
    brightness: Brightness.light,
    description: 'Calm clinic teal & fresh mint daylight',
    softSwatches: [Color(0xFFF2F6F5), Color(0xFF0A7868), Color(0xFFF6C967)],
    classicSwatches: [Color(0xFFF7F6F1), Color(0xFF7CE8C5), Color(0xFFFDE047)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.cobalt,
    name: 'Ocean Cobalt',
    shortName: 'Cobalt',
    brightness: Brightness.light,
    description: 'Crisp maritime blue & cool sky paper',
    softSwatches: [Color(0xFFF1F5FB), Color(0xFF1D56B8), Color(0xFF5BB5F5)],
    classicSwatches: [Color(0xFFF3F6FA), Color(0xFF84C9FF), Color(0xFFFDE047)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.terracotta,
    name: 'Terracotta Bloom',
    shortName: 'Coral',
    brightness: Brightness.light,
    description: 'Warm clay rosewood & sunlit linen',
    softSwatches: [Color(0xFFFAF4F0), Color(0xFFBE442E), Color(0xFFF3B46F)],
    classicSwatches: [Color(0xFFFAF5EE), Color(0xFFFFAE88), Color(0xFFFDE047)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.plum,
    name: 'Botanical Plum',
    shortName: 'Plum',
    brightness: Brightness.light,
    description: 'Serene iris indigo & soft pearl',
    softSwatches: [Color(0xFFF5F3FA), Color(0xFF5B3FD1), Color(0xFFC4B5FD)],
    classicSwatches: [Color(0xFFF6F4FA), Color(0xFFC4B5FD), Color(0xFFFDE047)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.sageDark,
    name: 'Sage Dark',
    shortName: 'Sage Dark',
    brightness: Brightness.dark,
    description: 'Restful forest moss & calm botanical sage',
    softSwatches: [Color(0xFF0E1410), Color(0xFF7AC493), Color(0xFFEFC45A)],
    classicSwatches: [Color(0xFF101612), Color(0xFF9ED8B0), Color(0xFFF2C94C)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.midnight,
    name: 'Midnight Teal',
    shortName: 'Midnight',
    brightness: Brightness.dark,
    description: 'Low-glare dark slate with luminous jade',
    softSwatches: [Color(0xFF0B1417), Color(0xFF2DD4BF), Color(0xFFF59E0B)],
    classicSwatches: [Color(0xFF101519), Color(0xFF5EEAD4), Color(0xFFFACC15)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.obsidian,
    name: 'Obsidian Violet',
    shortName: 'Obsidian',
    brightness: Brightness.dark,
    description: 'Deep carbon night mode with warm lilac',
    softSwatches: [Color(0xFF100E1B), Color(0xFFA78BFA), Color(0xFFFBBF24)],
    classicSwatches: [Color(0xFF141220), Color(0xFFC4B5FD), Color(0xFFFDE047)],
  ),
];

/// Returns metadata for [id], defaulting to Sage Botanical.
ColorThemeMeta getColorThemeMeta(ColorThemeId id) {
  for (final theme in kColorThemes) {
    if (theme.id == id) return theme;
  }
  return kColorThemes.first;
}

/// Extracts up to 2 uppercase initials from a person's name.
String getInitials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final first = parts.first;
    return (first.length >= 2 ? first.substring(0, 2) : first).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

/// Deterministic 0..4 index for avatar tint selection from a seed string.
int getAvatarToneIndex(String seed) {
  var hash = 0;
  for (var i = 0; i < seed.length; i++) {
    hash = ((hash * 31) + seed.codeUnitAt(i)) & 0x7fffffff;
  }
  return hash % 5;
}

/// Active UI style and color palette state.
@immutable
class AppearanceState {
  const AppearanceState({
    this.variant = UiVariant.soft,
    this.colorTheme = ColorThemeId.sage,
    this.classicRadius = ClassicRadius.soft,
  });

  final UiVariant variant;
  final ColorThemeId colorTheme;
  final ClassicRadius classicRadius;

  bool get isSoft => variant == UiVariant.soft;
  bool get isDark => themeMeta.isDark;
  ColorThemeMeta get themeMeta => getColorThemeMeta(colorTheme);

  AppearanceState copyWith({
    UiVariant? variant,
    ColorThemeId? colorTheme,
    ClassicRadius? classicRadius,
  }) {
    return AppearanceState(
      variant: variant ?? this.variant,
      colorTheme: colorTheme ?? this.colorTheme,
      classicRadius: classicRadius ?? this.classicRadius,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AppearanceState &&
            other.variant == variant &&
            other.colorTheme == colorTheme &&
            other.classicRadius == classicRadius);
  }

  @override
  int get hashCode => Object.hash(variant, colorTheme, classicRadius);
}
