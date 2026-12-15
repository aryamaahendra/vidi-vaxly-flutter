import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Card displayed when a Medical Record ID lookup returns 404 (not found).
///
/// Matches the `notFound` state card in `ScannerPage.tsx`.
class TriageNotFoundCard extends StatelessWidget {
  const TriageNotFoundCard({
    super.key,
    required this.medicalRecordId,
    required this.onScanAgain,
    this.onWalkInVisit,
  });

  final String medicalRecordId;
  final VoidCallback onScanAgain;
  final VoidCallback? onWalkInVisit;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return Semantics(
      liveRegion: true,
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(20),
        color: tokens.coralSoft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.scanNotFoundTitle,
              style: theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.crimson,
              ),
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                style: theme.typography.body.xs.copyWith(color: tokens.ink),
                children: [
                  TextSpan(text: context.l10n.scanNotFoundPrefix),
                  TextSpan(
                    text: medicalRecordId,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onWalkInVisit != null)
                  FButton(
                    key: const Key('triage_not_found_walk_in_button'),
                    onPress: onWalkInVisit,
                    child: Text(context.l10n.scanRecordWalkInVisit),
                  ),
                FButton(
                  key: const Key('triage_not_found_scan_again_button'),
                  variant: .outline,
                  onPress: onScanAgain,
                  child: Text(
                    context.l10n.scanNewScan,
                    style: theme.typography.body.xs.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
