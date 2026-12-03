import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Theme extension for the Raised Dock + Clean Fill bottom navigation bar.
@immutable
class RaisedNavColors extends ThemeExtension<RaisedNavColors> {
  const RaisedNavColors({
    required this.barSurfaceGlass,
    required this.barSurfaceSolid,
    required this.barBorder,
    required this.primary,
    required this.onPrimary,
    required this.activeText,
    required this.inactiveText,
    required this.primaryShadow,
    required this.shadowBlurRadius,
    required this.shadowOffset,
    required this.badgeBg,
  });

  final Color barSurfaceGlass;

  /// Solid surface color used for the 4px cutout ring around the raised Scan FAB.
  final Color barSurfaceSolid;
  final Color barBorder;
  final Color primary;
  final Color onPrimary;
  final Color activeText;
  final Color inactiveText;
  final Color primaryShadow;
  final double shadowBlurRadius;
  final Offset shadowOffset;
  final Color badgeBg;

  /// Sage Botanical (light) navigation tokens.
  static const light = RaisedNavColors(
    barSurfaceGlass: Color(0xE6FFFFFF), // rgba(255, 255, 255, 0.90)
    barSurfaceSolid: Color(0xFFFFFFFF),
    barBorder: Color(0x14122624), // rgba(18, 38, 36, 0.08)
    primary: Color(0xFF0A7868),
    onPrimary: Color(0xFFFFFFFF),
    activeText: Color(0xFF09685A),
    inactiveText: Color(0xFF4B6360),
    primaryShadow: Color(0x26000000), // 15% neutral black shadow
    shadowBlurRadius: 16,
    shadowOffset: Offset(0, 6),
    badgeBg: Color(0xFFDC2626),
  );

  /// Sage Dark navigation tokens.
  static const dark = RaisedNavColors(
    barSurfaceGlass: Color(0xE6141F18), // rgba(20, 31, 24, 0.90)
    barSurfaceSolid: Color(0xFF17221B),
    barBorder: Color(0x17EBF2EC), // rgba(235, 242, 236, 0.09)
    primary: Color(0xFF7AC493),
    onPrimary: Color(0xFF091E12),
    activeText: Color(0xFF9FDCB3),
    inactiveText: Color(0xFF98AB9D),
    primaryShadow: Color(0x4D000000), // 30% neutral black shadow
    shadowBlurRadius: 20,
    shadowOffset: Offset(0, 8),
    badgeBg: Color(0xFFDC2626),
  );

  @override
  RaisedNavColors copyWith({
    Color? barSurfaceGlass,
    Color? barSurfaceSolid,
    Color? barBorder,
    Color? primary,
    Color? onPrimary,
    Color? activeText,
    Color? inactiveText,
    Color? primaryShadow,
    double? shadowBlurRadius,
    Offset? shadowOffset,
    Color? badgeBg,
  }) {
    return RaisedNavColors(
      barSurfaceGlass: barSurfaceGlass ?? this.barSurfaceGlass,
      barSurfaceSolid: barSurfaceSolid ?? this.barSurfaceSolid,
      barBorder: barBorder ?? this.barBorder,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      activeText: activeText ?? this.activeText,
      inactiveText: inactiveText ?? this.inactiveText,
      primaryShadow: primaryShadow ?? this.primaryShadow,
      shadowBlurRadius: shadowBlurRadius ?? this.shadowBlurRadius,
      shadowOffset: shadowOffset ?? this.shadowOffset,
      badgeBg: badgeBg ?? this.badgeBg,
    );
  }

  @override
  RaisedNavColors lerp(ThemeExtension<RaisedNavColors>? other, double t) {
    if (other is! RaisedNavColors) return this;
    return RaisedNavColors(
      barSurfaceGlass: Color.lerp(barSurfaceGlass, other.barSurfaceGlass, t)!,
      barSurfaceSolid: Color.lerp(barSurfaceSolid, other.barSurfaceSolid, t)!,
      barBorder: Color.lerp(barBorder, other.barBorder, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      activeText: Color.lerp(activeText, other.activeText, t)!,
      inactiveText: Color.lerp(inactiveText, other.inactiveText, t)!,
      primaryShadow: Color.lerp(primaryShadow, other.primaryShadow, t)!,
      shadowBlurRadius:
          lerpDouble(shadowBlurRadius, other.shadowBlurRadius, t) ??
          shadowBlurRadius,
      shadowOffset:
          Offset.lerp(shadowOffset, other.shadowOffset, t) ?? shadowOffset,
      badgeBg: Color.lerp(badgeBg, other.badgeBg, t)!,
    );
  }
}
