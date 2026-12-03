import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Card displayed when a Medical Record ID lookup returns 404 (not found).
///
/// Provides:
/// - Prominent 404 icon and message showing the scanned/entered ID.
/// - "Scan Again" button resetting triage state to idle.
/// - "Register Child" button navigating to `/children/new`.
class TriageNotFoundCard extends StatelessWidget {
  const TriageNotFoundCard({
    super.key,
    required this.medicalRecordId,
    required this.onScanAgain,
  });

  final String medicalRecordId;
  final VoidCallback onScanAgain;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(24),
      borderColor: tokens.borderColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.coralSoft,
                shape: BoxShape.circle,
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Icon(FLucideIcons.userX, size: 40, color: tokens.crimson),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Child Record Not Found',
            style: AppTheme.displayTextStyle(context, fontSize: 18),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'No registered child matches Medical Record ID:',
            style: theme.typography.body.sm.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.paperAlt,
                borderRadius: BorderRadius.circular(tokens.badgeRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Text(
                medicalRecordId,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Verify the KMS card ID and try scanning again, or register this child as a new patient.',
            style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FButton(
                    key: const Key('triage_not_found_scan_again_button'),
                    variant: .outline,
                    size: .lg,
                    onPress: onScanAgain,
                    prefix: const Icon(FLucideIcons.refreshCw),
                    // Prevent label overflow inside FButton's internal Row on narrow screens.
                    child: const Flexible(
                      child: Text(
                        'Scan Again',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FButton(
                    key: const Key('triage_not_found_register_button'),
                    size: .lg,
                    onPress: () => context.push('/children/new'),
                    prefix: const Icon(FLucideIcons.userPlus),
                    // Prevent label overflow inside FButton's internal Row on narrow screens.
                    child: const Flexible(
                      child: Text(
                        'Register Child',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
