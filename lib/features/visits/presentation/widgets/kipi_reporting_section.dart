import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_record.dart';
import '../models/visit_form_data.dart';

/// Form section for reporting adverse post-immunization events (KIPI).
/// Links reactions strictly to the child's prior persisted immunization records.
class KipiReportingSection extends StatelessWidget {
  const KipiReportingSection({
    super.key,
    required this.enabled,
    required this.onEnabledChanged,
    required this.priorImmunizationsAsync,
    required this.reactionTypes,
    required this.kipiRows,
    required this.onAddKipiRow,
    required this.onRemoveKipiRow,
    required this.onPriorDoseChanged,
    required this.onReactionTypeChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onEnabledChanged;
  final AsyncValue<List<ImmunizationRecord>> priorImmunizationsAsync;
  final List<ReactionType> reactionTypes;
  final List<KipiReportRowData> kipiRows;
  final VoidCallback onAddKipiRow;
  final void Function(int index) onRemoveKipiRow;
  final void Function(int index, String? recordId) onPriorDoseChanged;
  final void Function(int index, String? reactionTypeId) onReactionTypeChanged;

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
                  Icons.report_problem_outlined,
                  size: 20,
                  color: colorScheme.error,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'KIPI Report (Adverse Event)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Switch.adaptive(
                  key: const Key('kipi_reporting_switch'),
                  value: enabled,
                  onChanged: onEnabledChanged,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Report adverse reactions to previously administered vaccine doses.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (enabled) ...[
              const SizedBox(height: 16),
              priorImmunizationsAsync.when(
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
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 20,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Failed to load prior immunization records: $err',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                data: (priorDoses) {
                  if (priorDoses.isEmpty) {
                    return Container(
                      key: const Key('kipi_no_prior_doses_notice'),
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
                            Icons.info_outline,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'No prior immunization records found for this child to link a KIPI report.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Reported Events',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          TextButton.icon(
                            key: const Key('add_kipi_row_button'),
                            onPressed: onAddKipiRow,
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Adverse Event'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (kipiRows.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            'Click "Add Adverse Event" to link a reaction to a prior dose.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: kipiRows.length,
                          separatorBuilder: (_, _) => const Divider(height: 24),
                          itemBuilder: (context, index) {
                            final row = kipiRows[index];

                            return Column(
                              key: Key('kipi_report_row_$index'),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: DropdownButtonFormField<String>(
                                        key: Key(
                                          'kipi_prior_dose_dropdown_$index',
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Prior Dose *',
                                          border: OutlineInputBorder(),
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                        ),
                                        initialValue: row.immunizationRecordId,
                                        isExpanded: true,
                                        items: priorDoses.map((rec) {
                                          final vaccineName =
                                              rec.vaccineNameSnapshot;
                                          final label =
                                              '$vaccineName #${rec.doseNumber} (${rec.createdAt.toIso8601String().substring(0, 10)})';
                                          return DropdownMenuItem<String>(
                                            value: rec.id,
                                            child: Text(
                                              label,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          );
                                        }).toList(),
                                        validator: (val) {
                                          if (!enabled) return null;
                                          return val == null || val.isEmpty
                                              ? 'Select prior dose'
                                              : null;
                                        },
                                        onChanged: (val) =>
                                            onPriorDoseChanged(index, val),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      key: Key('remove_kipi_button_$index'),
                                      icon: Icon(
                                        Icons.delete_outline,
                                        color: colorScheme.error,
                                      ),
                                      tooltip: 'Remove Event',
                                      onPressed: () => onRemoveKipiRow(index),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                DropdownButtonFormField<String>(
                                  key: Key(
                                    'kipi_reaction_type_dropdown_$index',
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: 'Reaction Type *',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 14,
                                    ),
                                  ),
                                  initialValue: row.reactionTypeId,
                                  isExpanded: true,
                                  items: reactionTypes.map((rt) {
                                    return DropdownMenuItem<String>(
                                      value: rt.id,
                                      child: Text(
                                        rt.description != null &&
                                                rt.description!.isNotEmpty
                                            ? '${rt.name} - ${rt.description}'
                                            : rt.name,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    );
                                  }).toList(),
                                  validator: (val) {
                                    if (!enabled) return null;
                                    return val == null || val.isEmpty
                                        ? 'Select reaction type'
                                        : null;
                                  },
                                  onChanged: (val) =>
                                      onReactionTypeChanged(index, val),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  key: Key('kipi_notes_field_$index'),
                                  controller: row.notesController,
                                  maxLines: 2,
                                  decoration: const InputDecoration(
                                    labelText: 'Clinical Notes (Optional)',
                                    hintText: 'Describe onset, symptoms, or interventions taken...',
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.all(12),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
