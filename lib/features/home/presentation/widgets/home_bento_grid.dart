import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../data/models/dashboard_summary.dart';

/// Unified 2×2 bento combining the single primary action (`Scan KMS Card`)
/// with the three tappable dashboard stats (`Children`, `Overdue`, `Facilities`).
///
/// Uses neutral `surface` stat cards and solid `primary` fill exclusively on
/// `Scan KMS Card`. Expands to a 4-column row on wide viewports (`>= 760px`).
class HomeBentoGrid extends StatelessWidget {
  const HomeBentoGrid({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;
    final colors = context.theme.colors;
    final overdueTone = summary.overdueCount > 0;
    final hasNoFacilities = summary.assignedFacilityCount == 0;

    final scanTile = _BentoScanTile(
      key: const Key('quick_action_scan'),
      title: l10n.homeQuickActionScan,
      subtitle: l10n.homeQuickActionScanSubtitle,
      backgroundColor: colors.primary,
      foregroundColor: colors.primaryForeground,
      onTap: () => context.go('/scan'),
    );

    final childrenTile = _BentoStatTile(
      key: const Key('kpi_total_children'),
      label: l10n.homeKpiTotalChildren,
      value: summary.totalChildren.toString(),
      icon: RemixIcons.group_line,
      iconColor: tokens.tealDeep,
      valueColor: tokens.ink,
      onTap: () => context.go('/children'),
    );

    final overdueTile = _BentoStatTile(
      key: const Key('kpi_overdue_children'),
      label: l10n.homeKpiOverdueChildren,
      value: summary.overdueCount.toString(),
      icon: RemixIcons.alert_line,
      iconColor: overdueTone ? clinicalColors.overdue : tokens.warnText,
      valueColor: overdueTone ? clinicalColors.overdue : tokens.ink,
      onTap: () => context.go('/overdue'),
    );

    final facilitiesTile = _BentoStatTile(
      key: const Key('kpi_assigned_facilities'),
      label: l10n.homeKpiAssignedFacilities,
      value: summary.assignedFacilityCount.toString(),
      icon: RemixIcons.hospital_line,
      iconColor: hasNoFacilities ? tokens.crimson : tokens.skyText,
      valueColor: tokens.ink,
      onTap: () => context.go('/profile'),
    );

    final allTiles = [scanTile, childrenTile, overdueTile, facilitiesTile];

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);

        if (constraints.maxWidth >= 760 * textScale) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final tile in allTiles) Expanded(child: tile)],
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: scanTile),
                  Expanded(child: childrenTile),
                ],
              ),
            ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: overdueTile),
                  Expanded(child: facilitiesTile),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BentoScanTile extends StatelessWidget {
  const _BentoScanTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final subtleFg = foregroundColor.withValues(alpha: 0.82);

    return AppSurfaceCard(
      onTap: onTap,
      color: backgroundColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ExcludeSemantics(
                child: Icon(
                  RemixIcons.qr_code_line,
                  size: 30,
                  color: foregroundColor,
                ),
              ),
              ExcludeSemantics(
                child: Icon(
                  RemixIcons.arrow_right_line,
                  size: 18,
                  color: subtleFg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: 16,
                  color: foregroundColor,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: typography.body.xs.copyWith(color: subtleFg),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BentoStatTile extends StatelessWidget {
  const _BentoStatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.valueColor,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color valueColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return AppSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 30, color: iconColor)),
              ExcludeSemantics(
                child: Icon(
                  RemixIcons.arrow_right_up_line,
                  size: 18,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                value,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ).copyWith(height: 1.05),
              ),
              const SizedBox(height: 2),
              // Matches the exact size and weight of the Scan subtitle (QR / cari manual).
              Text(
                label,
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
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
