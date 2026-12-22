import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';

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
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ExcludeSemantics(
                child: Icon(RemixIcons.qr_code_line, size: 20),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.homeQuickActionScan,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final registerButton = FButton.raw(
      key: const Key('quick_action_register'),
      variant: .outline,
      size: .lg,
      onPress: () => context.push('/children/new'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ExcludeSemantics(
                child: Icon(RemixIcons.user_add_line, size: 18),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  l10n.homeQuickActionRegisterChild,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final schedulesButton = FButton.raw(
      key: const Key('quick_action_schedules'),
      variant: .outline,
      size: .lg,
      onPress: () => context.push('/schedules'),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ExcludeSemantics(
                child: Icon(RemixIcons.calendar_line, size: 18),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(l10n.schedulesTitle, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );

    // Base quick-action arrangement on available content width (after sidebar)
    // and text scale so labels never truncate or overflow on 600–700px windows.
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final useRow = constraints.maxWidth >= 520 * textScale;

        if (!useRow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (includeScanAction) ...[
                scanButton,
                const SizedBox(height: 10),
              ],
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
      },
    );
  }
}
