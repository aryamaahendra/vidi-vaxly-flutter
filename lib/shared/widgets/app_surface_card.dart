import 'package:material_ui/material_ui.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Shared surface card adapting borders, radii, and elevation shadows to Forui [FCard].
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

    final card = FCard(
      clipBehavior: Clip.antiAlias,
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: color ?? tokens.surface,
            borderRadius: effectiveRadius,
            border: Border.all(
              color: borderColor ?? tokens.borderColor,
              width: borderWidth ?? tokens.borderWidth,
            ),
            boxShadow: shadows,
          ),
        ),
        padding: .value(EdgeInsets.zero),
      ),
      // TODO(issue-13): remove temporary Material transparency bridge once all screens migrate to Forui.
      child: Material(
        type: MaterialType.transparency,
        borderRadius: effectiveRadius,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );

    final result = onTap == null
        ? card
        : FTappable(
            onPress: onTap,
            builder: (_, _, child) => child!,
            child: card,
          );

    // TODO(issue-13): remove temporary FTheme bridge once all screens/tests wrap with ForuiWrapper.
    return FTheme(data: context.theme, child: result);
  }
}
