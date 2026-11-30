import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Interactive quick-select wrap chips displaying recommended and overdue doses
/// evaluated as of the selected visit date.
class RecommendedDosesSection extends StatelessWidget {
  const RecommendedDosesSection({
    super.key,
    required this.statusAsync,
    required this.selectedDoses,
    required this.onDoseToggled,
  });

  final AsyncValue<ImmunizationStatus> statusAsync;
  final List<({String vaccineId, int doseNumber})> selectedDoses;
  final void Function(DoseStatusResult dose) onDoseToggled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Text(
                'Recommended Doses (as of visit date)',
                style: AppTheme.displayTextStyle(context, fontSize: 15),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tap a recommended or overdue dose chip below to add or remove it from administered records.',
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 12),
          statusAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (err, _) => const AppAlertBanner(
              tone: AppAlertTone.danger,
              message: 'Unable to evaluate recommended doses for this date.',
            ),
            data: (status) {
              // Combine overdue and nextDue doses
              final allRecommended = <DoseStatusResult>[
                ...status.overdueDoses,
                ...status.nextDueDoses,
              ];

              // Deduplicate if identical vaccineId + doseNumber appears in both
              final seen = <String>{};
              final uniqueDoses = <DoseStatusResult>[];
              for (final d in allRecommended) {
                final key = '${d.vaccineId}_${d.doseNumber}';
                if (seen.add(key)) {
                  uniqueDoses.add(d);
                }
              }

              if (uniqueDoses.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.paperAlt,
                    borderRadius: BorderRadius.circular(
                      tokens.isSoft ? 12 : tokens.innerRadius,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        size: 20,
                        color: tokens.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No scheduled doses are due or overdue as of this visit date.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: uniqueDoses.map((dose) {
                  final isSelected = selectedDoses.any(
                    (s) =>
                        s.vaccineId == dose.vaccineId &&
                        s.doseNumber == dose.doseNumber,
                  );
                  final isOverdue = dose.status == DoseStatus.overdue;

                  return FilterChip(
                    key: Key(
                      'recommended_chip_${dose.vaccineId}_${dose.doseNumber}',
                    ),
                    label: Text('${dose.vaccineName} #${dose.doseNumber}'),
                    selected: isSelected,
                    avatar: isSelected
                        ? const Icon(Icons.check, size: 18)
                        : (isOverdue
                              ? Icon(
                                  Icons.warning_amber_rounded,
                                  size: 18,
                                  color: tokens.crimson,
                                )
                              : null),
                    backgroundColor: isOverdue ? tokens.coralSoft : null,
                    selectedColor: tokens.primarySoft,
                    onSelected: (_) => onDoseToggled(dose),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
