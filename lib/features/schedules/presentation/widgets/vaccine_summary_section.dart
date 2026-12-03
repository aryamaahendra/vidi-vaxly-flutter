import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/schedule_vaccine_summary.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Cold-chain preparation summary per vaccine.
class VaccineSummarySection extends StatelessWidget {
  const VaccineSummarySection({super.key, required this.summary});

  final List<ScheduleVaccineSummary> summary;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.syringe, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cold-Chain Vaccine Preparation',
                  style: AppTheme.displayTextStyle(context, fontSize: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (summary.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No vaccine dose preparation required for this session.',
                style: typography.body.sm.copyWith(color: tokens.inkMuted),
              ),
            )
          else
            ...summary.map((vac) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      vac.vaccineName,
                      style: typography.body.sm.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Suggested: ${vac.totalSuggestedDoses}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        color: tokens.inkMuted,
                      ),
                    ),
                    Text(
                      'Pending: ${vac.pendingDoses}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tokens.primary,
                      ),
                    ),
                    Text(
                      'Done: ${vac.administeredDoses}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        color: tokens.inkMuted,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
