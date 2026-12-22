import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../models/visit_form_data.dart';

/// Form section for managing administered immunization records during a clinical encounter.
class AdministeredDosesSection extends StatelessWidget {
  const AdministeredDosesSection({
    super.key,
    required this.doses,
    required this.vaccines,
    required this.duplicateError,
    required this.onAddDose,
    required this.onRemoveDose,
    required this.onVaccineChanged,
    required this.onDoseNumberChanged,
  });

  final List<AdministeredDoseRowData> doses;
  final List<Vaccine> vaccines;
  final String? duplicateError;
  final VoidCallback onAddDose;
  final void Function(int index) onRemoveDose;
  final void Function(int index, String? vaccineId) onVaccineChanged;
  final void Function(int index, int doseNumber) onDoseNumberChanged;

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
              Icon(RemixIcons.syringe_line, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitAdministeredTitle,
                  style: context.theme.typography.display.xs,
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: FButton(
                  key: const Key('add_dose_row_button'),
                  variant: .ghost,
                  size: .sm,
                  prefix: const Icon(RemixIcons.add_line, size: 16),
                  onPress: onAddDose,
                  child: Text(l10n.visitAddDoseButton),
                ),
              ),
            ],
          ),
          if (duplicateError != null) ...[
            const SizedBox(height: 8),
            AppAlertBanner(
              key: const Key('duplicate_dose_error_banner'),
              tone: AppAlertTone.danger,
              message: duplicateError!,
            ),
          ],
          const SizedBox(height: 12),
          if (doses.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  l10n.visitAdministeredEmpty,
                  style: typography.body.sm.copyWith(color: tokens.inkMuted),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: doses.length,
              separatorBuilder: (_, _) => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: FDivider(),
              ),
              itemBuilder: (context, index) {
                final row = doses[index];
                final selectedVaccine = vaccines
                    .where((v) => v.id == row.vaccineId)
                    .firstOrNull;

                // Determine available dose numbers from vaccine schedule or fallback 1..5
                final maxDoses = selectedVaccine?.doses.isNotEmpty == true
                    ? selectedVaccine!.doses.length
                    : 5;
                final doseOptions = List.generate(
                  maxDoses < 1 ? 1 : maxDoses,
                  (i) => i + 1,
                );

                return Column(
                  key: Key('administered_dose_row_$index'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          flex: 3,
                          child: FSelect<String>(
                            key: Key('vaccine_dropdown_$index'),
                            label: Text(l10n.visitVaccineRequiredLabel),
                            hint: l10n.visitVaccineHint,
                            control: FSelectControl.lifted(
                              value: row.vaccineId,
                              onChange: (val) => onVaccineChanged(index, val),
                            ),
                            items: {for (final v in vaccines) v.name: v.id},
                            validator: (val) => val == null || val.isEmpty
                                ? l10n.visitVaccineRequiredError
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: FSelect<int>(
                            key: Key('dose_number_dropdown_$index'),
                            label: Text(l10n.visitDoseNumberRequiredLabel),
                            control: FSelectControl.lifted(
                              value: doseOptions.contains(row.doseNumber)
                                  ? row.doseNumber
                                  : doseOptions.first,
                              onChange: (val) {
                                if (val != null) {
                                  onDoseNumberChanged(index, val);
                                }
                              },
                            ),
                            items: {
                              for (final doseNum in doseOptions)
                                l10n.immunizationDoseLabel(doseNum): doseNum,
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        FTooltip(
                          tipBuilder: (_, _) =>
                              Text(l10n.visitRemoveDoseTooltip),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: FButton.icon(
                              key: Key('remove_dose_button_$index'),
                              variant: .ghost,
                              onPress: () => onRemoveDose(index),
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
                    FTextFormField(
                      key: Key('lot_batch_field_$index'),
                      control: FTextFieldControl.managed(
                        controller: row.lotBatchController,
                      ),
                      label: Text(l10n.visitLotBatchFullLabel),
                      hint: l10n.visitLotBatchHint,
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}
