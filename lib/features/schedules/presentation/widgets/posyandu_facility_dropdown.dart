import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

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
        // Ensure selected value is present in items to avoid stale selection.
        final hasMatch =
            selectedFacilityId == null ||
            facilities.any((f) => f.id == selectedFacilityId);
        if (!hasMatch && selectedFacilityId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onChanged(null);
          });
        }
        final effectiveValue = hasMatch ? selectedFacilityId : null;

        return ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 240),
          child: FSelect<String?>.rich(
            key: const Key('schedules_filter_facility_dropdown'),
            hint: 'All Facilities',
            control: FSelectControl.managed(
              initial: effectiveValue,
              onChange: onChanged,
            ),
            format: (value) {
              if (value == null) return 'All Facilities';
              for (final f in facilities) {
                if (f.id == value) return f.name;
              }
              return 'All Facilities';
            },
            children: [
              const FSelectItem<String?>(
                title: Text('All Facilities'),
                value: null,
              ),
              for (final f in facilities)
                FSelectItem<String?>(
                  title: Text(f.name, overflow: TextOverflow.ellipsis),
                  value: f.id,
                ),
            ],
          ),
        );
      },
      loading: () =>
          const SizedBox(width: 20, height: 20, child: FCircularProgress()),
      error: (error, stackTrace) => FButton(
        variant: FButtonVariant.outline,
        size: FButtonSizeVariant.sm,
        onPress: onRetry,
        prefix: const Icon(FLucideIcons.refreshCw, size: 16),
        child: const Text('Retry facilities'),
      ),
    );
  }
}
