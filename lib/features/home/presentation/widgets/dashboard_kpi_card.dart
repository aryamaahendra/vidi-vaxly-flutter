import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// A tappable count and its label, with optional clinical emphasis.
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: effectiveIconColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  title,
                  style: typography.body.sm.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                Text(
                  value,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: typography.body.xl.fontSize,
                    fontWeight: FontWeight.w700,
                    color: effectiveValueColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
