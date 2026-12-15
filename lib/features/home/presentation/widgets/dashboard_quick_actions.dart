import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';

/// Prominent quick-action controls for Field Officers:
/// - Scan KMS Card -> navigates to `/scan` (omitted when already in Soft Care Hero CTA)
/// - Register Child -> navigates to `/children/new`
/// - Posyandu Schedules -> navigates to `/schedules`
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key, this.includeScanAction = true});

  final bool includeScanAction;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FLucideIcons.qrCode, size: 20),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.homeQuickActionScan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    final registerButton = FButton.raw(
      key: const Key('quick_action_register'),
      variant: .outline,
      size: .lg,
      onPress: () => context.push('/children/new'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FLucideIcons.userPlus, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.homeQuickActionRegisterChild,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    final schedulesButton = FButton.raw(
      key: const Key('quick_action_schedules'),
      variant: .outline,
      size: .lg,
      onPress: () => context.push('/schedules'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(FLucideIcons.calendar, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                l10n.schedulesTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (includeScanAction) ...[scanButton, const SizedBox(height: 10)],
          registerButton,
          const SizedBox(height: 10),
          schedulesButton,
        ],
      );
    }

    return Row(
      children: [
        if (includeScanAction) ...[
          Expanded(child: scanButton),
          const SizedBox(width: 12),
        ],
        Expanded(child: registerButton),
        const SizedBox(width: 12),
        Expanded(child: schedulesButton),
      ],
    );
  }
}
