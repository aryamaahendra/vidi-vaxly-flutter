import 'package:material_ui/material_ui.dart';

/// Curated clinical color palettes (Sage Botanical for light, Obsidian Violet for dark).
enum ColorThemeId { sage, obsidian }

/// Metadata and preview swatches for each color theme.
@immutable
class ColorThemeMeta {
  const ColorThemeMeta({
    required this.id,
    required this.name,
    required this.shortName,
    required this.brightness,
    required this.description,
    required this.swatches,
  });

  final ColorThemeId id;
  final String name;
  final String shortName;
  final Brightness brightness;
  final String description;

  /// Preview swatches for Classic UI style: [canvas, primary, accent].
  final List<Color> swatches;

  bool get isDark => brightness == Brightness.dark;
}

/// Curated color themes: Sage Botanical (light) and Obsidian Violet (dark).
const List<ColorThemeMeta> kColorThemes = [
  ColorThemeMeta(
    id: ColorThemeId.sage,
    name: 'Sage Botanical',
    shortName: 'Sage',
    brightness: Brightness.light,
    description: 'Calm clinic teal & fresh mint daylight',
    swatches: [Color(0xFFF7F6F1), Color(0xFF7CE8C5), Color(0xFFFDE047)],
  ),
  ColorThemeMeta(
    id: ColorThemeId.obsidian,
    name: 'Obsidian Violet',
    shortName: 'Obsidian',
    brightness: Brightness.dark,
    description: 'Deep carbon night mode with warm lilac',
    swatches: [Color(0xFF141220), Color(0xFFC4B5FD), Color(0xFFFDE047)],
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

/// Active color palette state (Classic UI style with Plush corner radius).
@immutable
class AppearanceState {
  const AppearanceState({this.colorTheme = ColorThemeId.sage});

  final ColorThemeId colorTheme;

  bool get isDark => themeMeta.isDark;
  ColorThemeMeta get themeMeta => getColorThemeMeta(colorTheme);

  AppearanceState copyWith({ColorThemeId? colorTheme}) {
    return AppearanceState(colorTheme: colorTheme ?? this.colorTheme);
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is AppearanceState && other.colorTheme == colorTheme);
  }

  @override
  int get hashCode => colorTheme.hashCode;
}
