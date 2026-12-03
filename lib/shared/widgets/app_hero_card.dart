import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Hero summary card using Forui [FCard] and [AppVisualTokens] surface styling.
class AppHeroCard extends StatelessWidget {
  const AppHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final radius = borderRadius ?? tokens.heroRadius;

    return FCard(
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
        padding: .value(EdgeInsets.zero),
      ),
      child: Padding(
        padding: padding,
        child: DefaultTextStyle.merge(
          style: TextStyle(color: tokens.ink),
          child: child,
        ),
      ),
    );
  }
}
