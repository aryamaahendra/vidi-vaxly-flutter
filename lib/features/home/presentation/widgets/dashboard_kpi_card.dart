import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// A tall tappable stat tile (S1): icon at top-left, tabular mono count, and
/// label underneath, with optional clinical emphasis.
class DashboardKpiCard extends StatelessWidget {
  const DashboardKpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.valueColor,
    this.backgroundColor,
    this.borderColor,
    this.iconColor,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color? valueColor;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final effectiveIconColor = iconColor ?? tokens.primary;
    final effectiveValueColor = valueColor ?? tokens.ink;

    return AppSurfaceCard(
      onTap: onTap,
      color: backgroundColor,
      borderColor: borderColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, color: effectiveIconColor, size: 22),
          ),
          const SizedBox(height: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: typography.body.xl2.fontSize,
                  fontWeight: FontWeight.w700,
                  color: effectiveValueColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: typography.body.xs.copyWith(
                  color: tokens.inkMuted,
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
