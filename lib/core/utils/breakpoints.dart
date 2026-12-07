import 'package:flutter/widgets.dart';

/// Material 3 Window Size Class breakpoints (in logical pixels).
///
/// All breakpoint definitions live exclusively in this file.
class Breakpoints {
  const Breakpoints._();

  /// Maximum width for compact window class (< 600).
  static const double compactMax = 599.0;

  /// Breakpoint between compact and medium (600).
  static const double medium = 600.0;

  /// Breakpoint between medium and expanded (840).
  static const double expanded = 840.0;

  /// Breakpoint between expanded and large (1200).
  static const double large = 1200.0;

  /// Breakpoint between large and extraLarge (1600).
  static const double extraLarge = 1600.0;
}

/// Material 3 Window Size Classes based on available width.
///
/// - [compact]: < 600 (typical phones in portrait)
/// - [medium]: 600 - 839 (foldables, small tablets, phones in landscape)
/// - [expanded]: 840 - 1199 (tablets in landscape, small laptop windows)
/// - [large]: 1200 - 1599 (desktop monitors, large tablets/laptops)
/// - [extraLarge]: >= 1600 (ultra-wide desktop displays)
enum WindowSize { compact, medium, expanded, large, extraLarge }

/// Maps an available width in logical pixels to a [WindowSize].
WindowSize getWindowSize(double width) {
  if (width < Breakpoints.medium) {
    return WindowSize.compact;
  } else if (width < Breakpoints.expanded) {
    return WindowSize.medium;
  } else if (width < Breakpoints.large) {
    return WindowSize.expanded;
  } else if (width < Breakpoints.extraLarge) {
    return WindowSize.large;
  } else {
    return WindowSize.extraLarge;
  }
}

/// Convenient [BuildContext] extensions for responsive window sizing.
///
/// Uses [MediaQuery.sizeOf] instead of `MediaQuery.of` to avoid rebuilds
/// when unrelated media query fields (e.g. padding/orientation/insets) change.
extension WindowSizeExtension on BuildContext {
  /// The current window size class based on screen width.
  WindowSize get windowSize => getWindowSize(MediaQuery.sizeOf(this).width);

  /// True if the screen width is compact (< 600).
  bool get isCompact => windowSize == WindowSize.compact;

  /// Bottom scroll padding to clear the floating dock on compact screens.
  double get floatingDockBottomPadding =>
      isCompact ? 88.0 + MediaQuery.paddingOf(this).bottom : 16.0;

  /// True if the screen width is medium or wider (>= 600).
  bool get isMediumUp =>
      windowSize == WindowSize.medium ||
      windowSize == WindowSize.expanded ||
      windowSize == WindowSize.large ||
      windowSize == WindowSize.extraLarge;

  /// True if the screen width is expanded or wider (>= 840).
  bool get isExpandedUp =>
      windowSize == WindowSize.expanded ||
      windowSize == WindowSize.large ||
      windowSize == WindowSize.extraLarge;
}
