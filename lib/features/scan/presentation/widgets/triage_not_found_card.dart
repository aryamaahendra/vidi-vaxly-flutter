import 'package:flutter/material.dart';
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
    final theme = Theme.of(context);
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(24),
      borderColor: tokens.isSoft ? tokens.dangerBorder : tokens.borderColor,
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
                border: tokens.isSoft
                    ? null
                    : Border.all(
                        color: tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
              ),
              child: Icon(
                Icons.person_off_rounded,
                size: 40,
                color: tokens.crimson,
              ),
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
            style: theme.textTheme.bodyMedium?.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.paperAlt,
                borderRadius: BorderRadius.circular(
                  tokens.isSoft ? 8 : tokens.badgeRadius,
                ),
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
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    key: const Key('triage_not_found_scan_again_button'),
                    onPressed: onScanAgain,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Scan Again'),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    key: const Key('triage_not_found_register_button'),
                    onPressed: () => context.push('/children/new'),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: const Text('Register Child'),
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
