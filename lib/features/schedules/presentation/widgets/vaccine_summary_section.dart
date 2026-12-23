import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/schedule_vaccine_summary.dart';
import '../../../../shared/widgets/app_surface_card.dart';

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
    final isComplete =
        vaccine.pendingDoses == 0 && vaccine.totalSuggestedDoses > 0;
    final progress = vaccine.totalSuggestedDoses > 0
        ? (vaccine.administeredDoses / vaccine.totalSuggestedDoses).clamp(
            0.0,
            1.0,
          )
        : 0.0;

    return SizedBox(
      width: 196,
      child: AppSurfaceCard(
        padding: const EdgeInsets.all(12),
        borderRadius: tokens.innerRadius,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    vaccine.vaccineName,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ),
                if (isComplete) ...[
                  const SizedBox(width: 8),
                  ExcludeSemantics(
                    child: Icon(
                      RemixIcons.checkbox_circle_line,
                      size: 16,
                      color: tokens.tealDeep,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vaccine.pendingDoses}',
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: isComplete ? tokens.inkMuted : tokens.ink,
                        ),
                      ),
                      Text(
                        l10n.scheduleVaccinePendingLabel,
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${vaccine.administeredDoses} / ${vaccine.totalSuggestedDoses}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: tokens.inkMuted,
                      ),
                    ),
                    Text(
                      l10n.scheduleVaccineDoneLabel,
                      style: typography.body.xs.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            FDeterminateProgress(value: progress),
          ],
        ),
      ),
    );
  }
}
