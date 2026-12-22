import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Contraindication notes card matching web `ChildContraindicationCard`.
/// Always visible in the child detail sidebar so clinicians explicitly see
/// either active contraindications or that none are recorded.
class ChildContraindicationCard extends StatelessWidget {
  const ChildContraindicationCard({super.key, this.notes});

  final String? notes;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final trimmedNotes = notes?.trim();
    final hasNotes = trimmedNotes != null && trimmedNotes.isNotEmpty;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      color: hasNotes ? tokens.ochreSoft : tokens.surface,
      borderColor: hasNotes ? tokens.warnBorder : tokens.borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                hasNotes ? RemixIcons.alert_line : RemixIcons.information_line,
                size: 16,
                color: hasNotes ? tokens.warnText : tokens.inkMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.childDetailContraindications,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: 15,
                    color: hasNotes ? tokens.warnText : tokens.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            hasNotes ? trimmedNotes : l10n.childContraindicationEmpty,
            style: typography.body.xs.copyWith(
              fontWeight: hasNotes ? FontWeight.w500 : FontWeight.w400,
              height: 1.45,
              color: hasNotes ? tokens.warnText : tokens.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
