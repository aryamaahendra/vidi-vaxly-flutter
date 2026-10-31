import 'package:flutter/widgets.dart';

import '../../core/utils/breakpoints.dart';

/// A max-width wrapper that centers its [child] and prevents content from stretching
/// too wide on tablets and desktop monitors.
///
/// It adds responsive horizontal margins that scale naturally with the window width:
/// - 16px on compact screens (< 600px)
/// - 24px on medium screens (600 - 839px)
/// - 32px on expanded screens and up (>= 840px)
///
/// Typical max width values:
/// - ~440 to 600 for forms / auth cards (default is 600)
/// - ~1200 for dashboards, grids, and content feeds
class ContentConstraint extends StatelessWidget {
  const ContentConstraint({
    super.key,
    required this.child,
    this.maxWidth = 600.0,
    this.padding,
  });

  /// The child widget to be constrained and centered.
  final Widget child;

  /// The maximum allowed width of the content area. Defaults to 600.
  final double maxWidth;

  /// Optional custom padding. If null, responsive horizontal padding
  /// based on window size is applied automatically.
  final EdgeInsetsGeometry? padding;

  EdgeInsetsGeometry _responsivePadding(BuildContext context) {
    if (padding != null) return padding!;

    final size = context.windowSize;
    final double horizontalPadding;
    switch (size) {
      case WindowSize.compact:
        horizontalPadding = 16.0;
      case WindowSize.medium:
        horizontalPadding = 24.0;
      case WindowSize.expanded:
      case WindowSize.large:
      case WindowSize.extraLarge:
        horizontalPadding = 32.0;
    }

    return EdgeInsets.symmetric(horizontal: horizontalPadding);
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: _responsivePadding(context),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}
