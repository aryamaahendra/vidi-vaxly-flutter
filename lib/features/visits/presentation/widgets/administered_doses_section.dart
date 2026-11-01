import 'package:flutter/material.dart';

import '../../../../shared/models/catalogs.dart';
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.vaccines_rounded,
                      size: 20,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Administered Immunizations',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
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
              Container(
                key: const Key('duplicate_dose_error_banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 18,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        duplicateError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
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
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: doses.length,
                separatorBuilder: (_, _) => const Divider(height: 24),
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
                                border: OutlineInputBorder(),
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
                                border: OutlineInputBorder(),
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
                              color: colorScheme.error,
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
                          border: OutlineInputBorder(),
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
      ),
    );
  }
}
