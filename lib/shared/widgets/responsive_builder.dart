import 'package:flutter/widgets.dart';

import '../../core/utils/breakpoints.dart';

/// Function signature for building a widget based on the current [WindowSize].
typedef ResponsiveWidgetBuilder = Widget Function(
  BuildContext context,
  WindowSize windowSize,
);

/// A responsive widget that selects the appropriate layout based on the available width.
///
/// Under the hood, this uses a [LayoutBuilder] so it reacts to the width provided by
/// its parent (such as a split pane or container), not solely the global screen width.
///
/// How fallback works:
/// - Provide [compact] (required), and optionally [medium] or [expanded].
/// - If [expanded] is omitted, expanded widths fall back to [medium], then [compact].
/// - If [medium] is omitted, medium widths fall back to [compact].
///
/// You can pass pre-built widgets ([compact], [medium], [expanded]) or dynamic builders
/// ([compactBuilder], [mediumBuilder], [expandedBuilder]).
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    this.compact,
    this.medium,
    this.expanded,
    this.compactBuilder,
    this.mediumBuilder,
    this.expandedBuilder,
  }) : assert(
         compact != null || compactBuilder != null,
         'Either compact widget or compactBuilder must be provided.',
       );

  final Widget? compact;
  final Widget? medium;
  final Widget? expanded;

  final ResponsiveWidgetBuilder? compactBuilder;
  final ResponsiveWidgetBuilder? mediumBuilder;
  final ResponsiveWidgetBuilder? expandedBuilder;

  Widget _buildFor(
    BuildContext context,
    WindowSize size,
    Widget? widget,
    ResponsiveWidgetBuilder? builder,
  ) {
    if (widget != null) return widget;
    if (builder != null) return builder(context, size);
    throw StateError('No widget or builder available for size $size');
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = getWindowSize(constraints.maxWidth);

        switch (size) {
          case WindowSize.expanded:
          case WindowSize.large:
          case WindowSize.extraLarge:
            if (expanded != null || expandedBuilder != null) {
              return _buildFor(context, size, expanded, expandedBuilder);
            }
            if (medium != null || mediumBuilder != null) {
              return _buildFor(context, size, medium, mediumBuilder);
            }
            return _buildFor(context, size, compact, compactBuilder);

          case WindowSize.medium:
            if (medium != null || mediumBuilder != null) {
              return _buildFor(context, size, medium, mediumBuilder);
            }
            return _buildFor(context, size, compact, compactBuilder);

          case WindowSize.compact:
            return _buildFor(context, size, compact, compactBuilder);
        }
      },
    );
  }
}
