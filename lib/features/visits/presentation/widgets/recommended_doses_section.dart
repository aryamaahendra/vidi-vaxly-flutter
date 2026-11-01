import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/immunization_status.dart';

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
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Recommended Doses (as of visit date)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Tap a recommended or overdue dose chip below to add or remove it from administered records.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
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
              error: (err, _) => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 20,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Unable to evaluate recommended doses for this date.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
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
                      color: colorScheme.surfaceContainerHighest.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 20,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No scheduled doses are due or overdue as of this visit date.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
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
                                    color: colorScheme.error,
                                  )
                                : null),
                      backgroundColor: isOverdue
                          ? colorScheme.errorContainer.withValues(alpha: 0.3)
                          : null,
                      selectedColor: colorScheme.primaryContainer,
                      onSelected: (_) => onDoseToggled(dose),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
