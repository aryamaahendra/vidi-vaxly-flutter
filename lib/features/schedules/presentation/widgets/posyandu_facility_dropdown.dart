import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/facility.dart';

/// Dropdown selector for active Posyandu Facilities in schedules filter bar.
class PosyanduFacilityDropdown extends StatelessWidget {
  const PosyanduFacilityDropdown({
    required this.facilitiesAsync,
    required this.selectedFacilityId,
    required this.onChanged,
    required this.onRetry,
    super.key,
  });

  final AsyncValue<List<Facility>> facilitiesAsync;
  final String? selectedFacilityId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return facilitiesAsync.when(
      data: (facilities) {
        // Ensure selected value is present in items to avoid DropdownButton assertion crash
        final hasMatch =
            selectedFacilityId == null ||
            facilities.any((f) => f.id == selectedFacilityId);
        if (!hasMatch && selectedFacilityId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onChanged(null);
          });
        }
        final effectiveValue = hasMatch ? selectedFacilityId : null;

        return Container(
          constraints: const BoxConstraints(maxWidth: 240),
          child: DropdownButton<String?>(
            key: const Key('schedules_filter_facility_dropdown'),
            value: effectiveValue,
            isExpanded: true,
            hint: const Text('All Facilities'),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All Facilities', overflow: TextOverflow.ellipsis),
              ),
              ...facilities.map(
                (f) => DropdownMenuItem<String?>(
                  value: f.id,
                  child: Text(f.name, overflow: TextOverflow.ellipsis),
                ),
              ),
            ],
            onChanged: onChanged,
          ),
        );
      },
      loading: () => const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (error, stackTrace) => ActionChip(
        avatar: const Icon(Icons.refresh, size: 16),
        label: const Text('Retry facilities'),
        onPressed: onRetry,
      ),
    );
  }
}
