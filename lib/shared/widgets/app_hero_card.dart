import 'package:flutter/material.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Hero summary card using a 135° gradient in Soft Care or a crisp bordered surface in Classic.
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

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.isSoft ? null : tokens.surface,
        gradient: tokens.isSoft
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tokens.heroFrom, tokens.heroTo],
              )
            : null,
        borderRadius: BorderRadius.circular(radius),
        border: tokens.isSoft
            ? null
            : Border.all(color: tokens.borderColor, width: tokens.borderWidth),
        boxShadow: tokens.heroShadows,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: tokens.isSoft ? tokens.heroText : tokens.ink),
        child: child,
      ),
    );
  }
}
