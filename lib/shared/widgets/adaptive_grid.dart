import 'package:flutter/widgets.dart';

import '../../core/utils/breakpoints.dart';

/// Helper utilities and widgets for building responsive grid layouts.
///
/// Automatically adjusts column counts according to the Material 3 window size class:
/// - 1 column on compact (< 600px)
/// - 2 columns on medium (600 - 839px)
/// - 3 columns on expanded (840 - 1199px)
/// - 4 columns on large & extraLarge (>= 1200px)
class AdaptiveGrid {
  const AdaptiveGrid._();

  /// Calculates the recommended column count for a given [WindowSize].
  static int columnCount(WindowSize windowSize) {
    switch (windowSize) {
      case WindowSize.compact:
        return 1;
      case WindowSize.medium:
        return 2;
      case WindowSize.expanded:
        return 3;
      case WindowSize.large:
      case WindowSize.extraLarge:
        return 4;
    }
  }

  /// Calculates the recommended column count based on [BuildContext.windowSize].
  static int columnCountFor(BuildContext context) =>
      columnCount(context.windowSize);

  /// Creates a responsive [SliverGridDelegateWithFixedCrossAxisCount] based on [WindowSize].
  static SliverGridDelegateWithFixedCrossAxisCount fixedCrossAxis({
    required WindowSize windowSize,
    double crossAxisSpacing = 16.0,
    double mainAxisSpacing = 16.0,
    double childAspectRatio = 1.0,
    double? mainAxisExtent,
  }) {
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columnCount(windowSize),
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
      childAspectRatio: childAspectRatio,
      mainAxisExtent: mainAxisExtent,
    );
  }

  /// Creates a responsive [SliverGridDelegateWithMaxCrossAxisExtent] useful when items
  /// should have a fixed maximum width rather than explicit column counts.
  static SliverGridDelegateWithMaxCrossAxisExtent maxCrossAxis({
    double maxCrossAxisExtent = 320.0,
    double crossAxisSpacing = 16.0,
    double mainAxisSpacing = 16.0,
    double childAspectRatio = 1.0,
    double? mainAxisExtent,
  }) {
    return SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: maxCrossAxisExtent,
      crossAxisSpacing: crossAxisSpacing,
      mainAxisSpacing: mainAxisSpacing,
      childAspectRatio: childAspectRatio,
      mainAxisExtent: mainAxisExtent,
    );
  }
}
