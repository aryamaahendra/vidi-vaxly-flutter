import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Card displaying a single KPI metric on the Field Dashboard.
///
/// Features customizable semantic tones (such as warning/danger when overdue > 0),
/// tabular monospace numerals, and Soft Care / Classic token adaptation.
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
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: effectiveIconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(tokens.innerRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Icon(icon, color: effectiveIconColor, size: 22),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 24,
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
