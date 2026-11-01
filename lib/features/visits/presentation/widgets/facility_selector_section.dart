import 'package:flutter/material.dart';

import '../../../../shared/models/facility.dart';

/// Form section for selecting the clinical encounter facility.
/// Displays smart default pre-selection, ambiguous selection state,
/// or a warning banner if 0 facilities are assigned to the worker.
class FacilitySelectorSection extends StatelessWidget {
  const FacilitySelectorSection({
    super.key,
    required this.facilities,
    required this.selectedFacilityId,
    required this.onFacilityChanged,
    required this.hasNoFacilitiesAssigned,
  });

  final List<Facility> facilities;
  final String? selectedFacilityId;
  final ValueChanged<String?> onFacilityChanged;
  final bool hasNoFacilitiesAssigned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (hasNoFacilitiesAssigned) {
      return Container(
        key: const Key('zero_facility_guard_banner'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.error),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, color: colorScheme.error),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No Assigned Facilities',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.onErrorContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'No assigned facilities. Please contact an administrator to assign a facility to your account.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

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
                  Icons.local_hospital_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Encounter Facility',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const Key('facility_dropdown'),
              decoration: const InputDecoration(
                labelText: 'Health Facility *',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
              ),
              initialValue: selectedFacilityId,
              isExpanded: true,
              items: facilities.map((f) {
                return DropdownMenuItem<String>(
                  value: f.id,
                  child: Text(
                    '${f.name} (${f.type.name.toUpperCase()})',
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              validator: (val) => val == null || val.isEmpty
                  ? 'Please select a facility'
                  : null,
              onChanged: onFacilityChanged,
            ),
          ],
        ),
      ),
    );
  }
}
