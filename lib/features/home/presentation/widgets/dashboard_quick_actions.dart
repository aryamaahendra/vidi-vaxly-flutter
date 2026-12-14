import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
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

    final registerButton = FButton.raw(
      key: const Key('quick_action_register'),
      variant: .outline,
      size: .lg,
      onPress: () => context.push('/children/new'),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FLucideIcons.userPlus, size: 18),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Register Child',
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
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(FLucideIcons.calendar, size: 18),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Posyandu Schedules',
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
