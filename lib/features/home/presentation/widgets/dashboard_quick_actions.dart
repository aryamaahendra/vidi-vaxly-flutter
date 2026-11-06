import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/breakpoints.dart';

/// Prominent quick-action controls for Field Officers:
/// - Scan KMS Card -> navigates to `/scan`
/// - Register Child -> navigates to `/children/new`
/// - Posyandu Schedules -> navigates to `/schedules`
class DashboardQuickActions extends StatelessWidget {
  const DashboardQuickActions({super.key});

  @override
  Widget build(BuildContext context) {
    final isCompact = context.isCompact;

    final scanButton = FilledButton.icon(
      key: const Key('quick_action_scan'),
      onPressed: () => context.go('/scan'),
      icon: const Icon(Icons.qr_code_scanner_rounded, size: 22),
      label: const Text('Scan KMS Card'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final registerButton = FilledButton.tonalIcon(
      key: const Key('quick_action_register'),
      onPressed: () => context.push('/children/new'),
      icon: const Icon(Icons.person_add_rounded, size: 22),
      label: const Text('Register Child'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final schedulesButton = FilledButton.tonalIcon(
      key: const Key('quick_action_schedules'),
      onPressed: () => context.push('/schedules'),
      icon: const Icon(Icons.calendar_month_rounded, size: 22),
      label: const Text('Posyandu Schedules'),
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    if (isCompact) {
      // Stack buttons vertically on compact screens with full width and min 48px height
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          scanButton,
          const SizedBox(height: 12),
          registerButton,
          const SizedBox(height: 12),
          schedulesButton,
        ],
      );
    }

    // Side-by-side on medium and wider screens
    return Row(
      children: [
        Expanded(child: scanButton),
        const SizedBox(width: 16),
        Expanded(child: registerButton),
        const SizedBox(width: 16),
        Expanded(child: schedulesButton),
      ],
    );
  }
}
