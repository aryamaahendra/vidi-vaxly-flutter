import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_record.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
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
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.triangleAlert, size: 20, color: tokens.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'KIPI Report (Adverse Event)',
                  style: context.theme.typography.display.xs,
                ),
              ),
              FSwitch(
                key: const Key('kipi_reporting_switch'),
                value: enabled,
                onChange: onEnabledChanged,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Report adverse reactions to previously administered vaccine doses.',
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
          if (enabled) ...[
            const SizedBox(height: 16),
            priorImmunizationsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: FCircularProgress(size: .sm)),
              ),
              error: (err, _) => AppAlertBanner(
                tone: AppAlertTone.danger,
                message: 'Failed to load prior immunization records: $err',
              ),
              data: (priorDoses) {
                if (priorDoses.isEmpty) {
                  return Container(
                    key: const Key('kipi_no_prior_doses_notice'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.paperAlt,
                      borderRadius: BorderRadius.circular(tokens.innerRadius),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          FLucideIcons.info,
                          size: 20,
                          color: tokens.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'No prior immunization records found for this child to link a KIPI report.',
                            style: typography.body.sm.copyWith(
                              color: tokens.inkMuted,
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
                      children: [
                        Expanded(
                          child: Text(
                            'Reported Events',
                            style: context.theme.typography.display.xs,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: FButton(
                            key: const Key('add_kipi_row_button'),
                            variant: .ghost,
                            size: .sm,
                            prefix: const Icon(FLucideIcons.plus, size: 16),
                            onPress: onAddKipiRow,
                            child: const Text('Add Adverse Event'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (kipiRows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Click "Add Adverse Event" to link a reaction to a prior dose.',
                          style: typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: kipiRows.length,
                        separatorBuilder: (_, _) => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: FDivider(),
                        ),
                        itemBuilder: (context, index) {
                          final row = kipiRows[index];

                          return Column(
                            key: Key('kipi_report_row_$index'),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: FSelect<String>(
                                      key: Key(
                                        'kipi_prior_dose_dropdown_$index',
                                      ),
                                      label: const Text('Prior Dose *'),
                                      hint: 'Select prior dose',
                                      control: FSelectControl.lifted(
                                        value: row.immunizationRecordId,
                                        onChange: (val) =>
                                            onPriorDoseChanged(index, val),
                                      ),
                                      items: {
                                        for (final rec in priorDoses)
                                          '${rec.vaccineNameSnapshot} #${rec.doseNumber} (${rec.createdAt.toIso8601String().substring(0, 10)})':
                                              rec.id,
                                      },
                                      validator: (val) {
                                        if (!enabled) return null;
                                        return val == null || val.isEmpty
                                            ? 'Select prior dose'
                                            : null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FTooltip(
                                    tipBuilder: (_, _) =>
                                        const Text('Remove Event'),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minWidth: 48,
                                        minHeight: 48,
                                      ),
                                      child: FButton.icon(
                                        key: Key('remove_kipi_button_$index'),
                                        variant: .ghost,
                                        onPress: () => onRemoveKipiRow(index),
                                        child: Icon(
                                          FLucideIcons.trash2,
                                          size: 18,
                                          color: tokens.crimson,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              FSelect<String>(
                                key: Key('kipi_reaction_type_dropdown_$index'),
                                label: const Text('Reaction Type *'),
                                hint: 'Select reaction type',
                                control: FSelectControl.lifted(
                                  value: row.reactionTypeId,
                                  onChange: (val) =>
                                      onReactionTypeChanged(index, val),
                                ),
                                items: {
                                  for (final rt in reactionTypes)
                                    rt.description != null &&
                                                rt.description!.isNotEmpty
                                            ? '${rt.name} - ${rt.description}'
                                            : rt.name:
                                        rt.id,
                                },
                                validator: (val) {
                                  if (!enabled) return null;
                                  return val == null || val.isEmpty
                                      ? 'Select reaction type'
                                      : null;
                                },
                              ),
                              const SizedBox(height: 12),
                              FTextFormField(
                                key: Key('kipi_notes_field_$index'),
                                control: FTextFieldControl.managed(
                                  controller: row.notesController,
                                ),
                                maxLines: 2,
                                label: const Text('Clinical Notes (Optional)'),
                                hint: 'Describe onset, symptoms, or interventions taken...',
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
    );
  }
}
