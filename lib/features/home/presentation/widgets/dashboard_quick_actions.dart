import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Prominent quick-action controls for Field Officers:
/// - Scan KMS Card -> navigates to `/scan` (omitted when already in Soft Care Hero CTA)
/// - Register Child -> navigates to `/children/new`
/// - Posyandu Schedules -> navigates to `/schedules`
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key, this.includeScanAction = true});

  final bool includeScanAction;

  @override
  Widget build(BuildContext context) {
    final isCompact = context.isCompact;
    final tokens = context.visualTokens;

    final scanButton = FButton.raw(
      key: const Key('quick_action_scan'),
      size: .lg,
      style: .delta(
        decoration: .delta([
          .all(
            .value(
              BoxDecoration(
                color: context.theme.colors.primary,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
            ),
          ),
        ]),
      ),
      onPress: () => context.go('/scan'),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FLucideIcons.qrCode, size: 20),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Scan KMS Card',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    final registerCard = _QuickActionTile(
      key: const Key('quick_action_register'),
      icon: FLucideIcons.userPlus,
      iconBg: tokens.primarySoft,
      iconFg: tokens.primarySoftText,
      label: 'Register Child',
      onTap: () => context.push('/children/new'),
    );

    final schedulesCard = _QuickActionTile(
      key: const Key('quick_action_schedules'),
      icon: FLucideIcons.calendar,
      iconBg: tokens.ochreSoft,
      iconFg: tokens.warnText,
      label: 'Posyandu Schedules',
      onTap: () => context.push('/schedules'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!includeScanAction)
          Row(
            children: [
              Expanded(child: registerCard),
              const SizedBox(width: 12),
              Expanded(child: schedulesCard),
            ],
          )
        else if (isCompact)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              scanButton,
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: registerCard),
                  const SizedBox(width: 10),
                  Expanded(child: schedulesCard),
                ],
              ),
            ],
          )
        else
          Row(
            children: [
              Expanded(child: scanButton),
              const SizedBox(width: 12),
              Expanded(child: registerCard),
              const SizedBox(width: 12),
              Expanded(child: schedulesCard),
            ],
          ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    super.key,
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return AppSurfaceCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(tokens.innerRadius),
              border: Border.all(color: tokens.borderColor, width: 1.25),
            ),
            child: Icon(icon, size: 18, color: iconFg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.sm.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Icon(FLucideIcons.chevronRight, size: 18, color: tokens.inkMuted),
        ],
      ),
    );
  }
}
