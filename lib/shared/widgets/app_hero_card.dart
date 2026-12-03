import 'package:material_ui/material_ui.dart';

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
        color: tokens.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: tokens.ink),
        child: child,
      ),
    );
  }
}
