import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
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
    final l10n = context.l10n;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(RemixIcons.alert_line, size: 20, color: tokens.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitKipiSectionTitle,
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
            l10n.visitKipiSectionSubtitle,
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
                title: l10n.visitKipiPriorLoadError,
                message: localizeError(err, l10n),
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
                          RemixIcons.information_line,
                          size: 20,
                          color: tokens.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.visitKipiNoPriorDoses,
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
                            l10n.visitKipiReportedEvents,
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
                            prefix: const Icon(RemixIcons.add_line, size: 16),
                            onPress: onAddKipiRow,
                            child: Text(l10n.visitKipiAddEvent),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (kipiRows.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          l10n.visitKipiEmptyRows,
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
                                      label: Text(l10n.visitKipiPriorDoseLabel),
                                      hint: l10n.visitKipiPriorDoseHint,
                                      control: FSelectControl.lifted(
                                        value: row.immunizationRecordId,
                                        onChange: (val) =>
                                            onPriorDoseChanged(index, val),
                                      ),
                                      items: {
                                        for (final rec in priorDoses)
                                          '${rec.vaccineNameSnapshot} #${rec.doseNumber} (${formatUtcDate(rec.createdAt, l10n: l10n)})':
                                              rec.id,
                                      },
                                      validator: (val) {
                                        if (!enabled) return null;
                                        return val == null || val.isEmpty
                                            ? l10n.visitKipiPriorDoseHint
                                            : null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FTooltip(
                                    tipBuilder: (_, _) =>
                                        Text(l10n.visitKipiRemoveEventTooltip),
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
                                          RemixIcons.delete_bin_line,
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
                                label: Text(l10n.visitKipiReactionTypeLabel),
                                hint: l10n.visitKipiReactionTypeHint,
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
                                      ? l10n.visitKipiReactionTypeHint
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
                                label: Text(l10n.visitKipiNotesLabel),
                                hint: l10n.visitKipiNotesHint,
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
