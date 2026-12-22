import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Card displayed when a Medical Record ID lookup returns either a confirmed
/// server 404 or a local-cache miss while offline.
class TriageNotFoundCard extends StatelessWidget {
  const TriageNotFoundCard({
    super.key,
    required this.medicalRecordId,
    required this.onScanAgain,
    this.isOfflineMiss = false,
    this.onRetry,
    this.onWalkInVisit,
  });

  final String medicalRecordId;
  final VoidCallback onScanAgain;
  final bool isOfflineMiss;
  final VoidCallback? onRetry;
  final VoidCallback? onWalkInVisit;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    final bg = isOfflineMiss ? tokens.ochreSoft : tokens.coralSoft;
    final fg = isOfflineMiss ? tokens.warnText : tokens.crimson;

    return Semantics(
      liveRegion: true,
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(20),
        color: bg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isOfflineMiss
                  ? l10n.scanOfflineNotFoundTitle
                  : l10n.scanNotFoundTitle,
              style: AppTheme.displayTextStyle(
                context,
                fontSize: theme.typography.body.md.fontSize,
                color: fg,
              ),
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                style: theme.typography.body.xs.copyWith(
                  color: tokens.ink,
                  height: 1.45,
                ),
                children: [
                  TextSpan(
                    text: isOfflineMiss
                        ? l10n.scanOfflineNotFoundPrefix
                        : l10n.scanNotFoundPrefix,
                  ),
                  TextSpan(
                    text: medicalRecordId,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: theme.typography.body.xs.fontSize,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
            if (isOfflineMiss) ...[
              const SizedBox(height: 6),
              Text(
                l10n.scanOfflineNotFoundHint,
                style: theme.typography.body.xs.copyWith(
                  color: fg,
                  height: 1.45,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (isOfflineMiss && onRetry != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: FButton(
                      key: const Key('triage_offline_retry_button'),
                      onPress: onRetry,
                      prefix: const Icon(RemixIcons.refresh_line, size: 16),
                      child: Text(l10n.commonRetry),
                    ),
                  ),
                if (onWalkInVisit != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: FButton(
                      key: const Key('triage_not_found_walk_in_button'),
                      onPress: onWalkInVisit,
                      child: Text(l10n.scanRecordWalkInVisit),
                    ),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FButton(
                    key: const Key('triage_not_found_scan_again_button'),
                    variant: .outline,
                    onPress: onScanAgain,
                    child: Text(
                      l10n.scanNewScan,
                      style: theme.typography.body.xs.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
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
