import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/schedule_vaccine_summary.dart';

/// Cold-chain preparation summary rendered directly on the page background
/// with a horizontal strip of compact vaccine cards.
class VaccineSummarySection extends StatelessWidget {
  const VaccineSummarySection({super.key, required this.summary});

  final List<ScheduleVaccineSummary> summary;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Plain section title matching EligibleChildrenSection
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.scheduleVaccineSummaryTitle,
                style: AppTheme.displayTextStyle(context, fontSize: 17),
              ),
            ),
            if (summary.isNotEmpty)
              Text(
                '${summary.length}',
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (summary.isEmpty)
          Text(
            l10n.scheduleVaccineSummaryEmpty,
            style: typography.body.sm.copyWith(color: tokens.inkMuted),
          )
        else
          // IntrinsicHeight avoids fixed card height so large system fonts never clip
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < summary.length; i++) ...[
                    if (i > 0) const SizedBox(width: 10),
                    _VaccinePrepCard(vaccine: summary[i]),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _VaccinePrepCard extends StatelessWidget {
  const _VaccinePrepCard({required this.vaccine});

  final ScheduleVaccineSummary vaccine;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Container(
      constraints: const BoxConstraints(minWidth: 164),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.innerRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            vaccine.vaccineName,
            style: typography.body.sm.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.scheduleVaccinePending(vaccine.pendingDoses),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.scheduleVaccineSuggested(vaccine.totalSuggestedDoses),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 11,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.scheduleVaccineDone(vaccine.administeredDoses),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 11,
              color: tokens.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
