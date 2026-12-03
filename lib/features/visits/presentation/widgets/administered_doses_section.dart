import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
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
    final theme = Theme.of(context);
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.vaccines_rounded, size: 20, color: tokens.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Administered Immunizations',
                    style: AppTheme.displayTextStyle(context, fontSize: 16),
                  ),
                ],
              ),
              TextButton.icon(
                key: const Key('add_dose_row_button'),
                onPressed: onAddDose,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add Dose'),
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
                  'No immunizations added for this visit yet.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.inkMuted,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: doses.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 24, color: tokens.divider),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: DropdownButtonFormField<String>(
                            key: Key('vaccine_dropdown_$index'),
                            decoration: const InputDecoration(
                              labelText: 'Vaccine *',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                            ),
                            initialValue: row.vaccineId,
                            isExpanded: true,
                            items: vaccines.map((v) {
                              return DropdownMenuItem<String>(
                                value: v.id,
                                child: Text(
                                  v.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            validator: (val) => val == null || val.isEmpty
                                ? 'Select a vaccine'
                                : null,
                            onChanged: (val) => onVaccineChanged(index, val),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<int>(
                            key: Key('dose_number_dropdown_$index'),
                            decoration: const InputDecoration(
                              labelText: 'Dose # *',
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                            ),
                            initialValue: doseOptions.contains(row.doseNumber)
                                ? row.doseNumber
                                : doseOptions.first,
                            items: doseOptions.map((doseNum) {
                              return DropdownMenuItem<int>(
                                value: doseNum,
                                child: Text('Dose $doseNum'),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                onDoseNumberChanged(index, val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          key: Key('remove_dose_button_$index'),
                          icon: Icon(
                            Icons.delete_outline,
                            color: tokens.crimson,
                          ),
                          tooltip: 'Remove Dose',
                          onPressed: () => onRemoveDose(index),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: Key('lot_batch_field_$index'),
                      controller: row.lotBatchController,
                      decoration: const InputDecoration(
                        labelText: 'Lot / Batch Number (Optional)',
                        hintText: 'e.g., LOT-2024-X1',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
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
