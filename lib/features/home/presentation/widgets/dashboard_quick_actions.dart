import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Quick-action grid (G3): left-aligned icon-on-top tiles with title and
/// short subtitle in a 2×2 grid on compact/medium screens and a 4-column row
/// on wide screens.
///
/// - Scan KMS Card -> `/scan` (primary fill)
/// - Register Child -> `/children/new`
/// - Posyandu Schedules -> `/schedules`
/// - Overdue Follow-up -> `/overdue`
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key, this.includeScanAction = true});

  final bool includeScanAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;
    final colors = context.theme.colors;

    final tiles = <Widget>[
      if (includeScanAction)
        _QuickActionTile(
          key: const Key('quick_action_scan'),
          icon: RemixIcons.qr_code_line,
          title: l10n.homeQuickActionScan,
          subtitle: l10n.homeQuickActionScanSubtitle,
          backgroundColor: colors.primary,
          foregroundColor: colors.primaryForeground,
          subtitleColor: colors.primaryForeground.withValues(alpha: 0.85),
          iconColor: colors.primaryForeground,
          onTap: () => context.go('/scan'),
        ),
      _QuickActionTile(
        key: const Key('quick_action_register'),
        icon: RemixIcons.user_add_line,
        title: l10n.homeQuickActionRegisterChild,
        subtitle: l10n.homeQuickActionRegisterChildSubtitle,
        iconColor: tokens.tealDeep,
        onTap: () => context.push('/children/new'),
      ),
      _QuickActionTile(
        key: const Key('quick_action_schedules'),
        icon: RemixIcons.calendar_line,
        title: l10n.schedulesTitle,
        subtitle: l10n.homeQuickActionSchedulesSubtitle,
        iconColor: tokens.skyText,
        onTap: () => context.push('/schedules'),
      ),
      _QuickActionTile(
        key: const Key('quick_action_overdue'),
        icon: RemixIcons.alert_line,
        title: l10n.homeQuickActionOverdue,
        subtitle: l10n.homeQuickActionOverdueSubtitle,
        iconColor: clinicalColors.overdue,
        onTap: () => context.go('/overdue'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);

        if (constraints.maxWidth < 260 * textScale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: tiles,
          );
        }

        if (constraints.maxWidth >= 760 * textScale) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [for (final tile in tiles) Expanded(child: tile)],
            ),
          );
        }

        // 2-column grid for compact and medium widths.
        final rows = <Widget>[];
        for (var i = 0; i < tiles.length; i += 2) {
          final hasSecond = i + 1 < tiles.length;
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Expanded(child: tiles[i]),
                  Expanded(
                    child: hasSecond ? tiles[i + 1] : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: rows,
        );
      },
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.backgroundColor,
    this.foregroundColor,
    this.subtitleColor,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? subtitleColor;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final effectiveForeground = foregroundColor ?? tokens.ink;
    final effectiveSubtitle = subtitleColor ?? tokens.inkMuted;
    final effectiveIconColor = iconColor ?? effectiveForeground;

    return AppSurfaceCard(
      onTap: onTap,
      color: backgroundColor,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 22, color: effectiveIconColor),
          ),
          const SizedBox(height: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: typography.body.sm.copyWith(
                  color: effectiveForeground,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: typography.body.xs.copyWith(
                  color: effectiveSubtitle,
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
