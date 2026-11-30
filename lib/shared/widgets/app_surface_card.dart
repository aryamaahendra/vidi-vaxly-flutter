import 'package:flutter/material.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Shared surface card adapting borders, radii, and elevation shadows to Soft Care vs Classic.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.borderRadius,
    this.borderColor,
    this.borderWidth,
    this.shadows,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double? borderRadius;
  final Color? borderColor;
  final double? borderWidth;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final radius = borderRadius ?? tokens.cardRadius;
    final effectiveRadius = BorderRadius.circular(radius);

    return Container(
      decoration: BoxDecoration(
        color: color ?? tokens.surface,
        borderRadius: effectiveRadius,
        border: Border.all(
          color: borderColor ?? tokens.borderColor,
          width: borderWidth ?? tokens.borderWidth,
        ),
        boxShadow: shadows ?? tokens.cardShadows,
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: effectiveRadius,
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: effectiveRadius,
                hoverColor: tokens.surfaceHover.withValues(alpha: 0.6),
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );
  }
}
