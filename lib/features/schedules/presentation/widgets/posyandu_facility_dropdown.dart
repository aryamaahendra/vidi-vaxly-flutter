import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/l10n/l10n_extensions.dart';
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
    final l10n = context.l10n;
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
            hint: l10n.schedulesAllFacilities,
            control: FSelectControl.lifted(
              value: effectiveValue,
              onChange: onChanged,
            ),
            format: (value) {
              if (value == null) return l10n.schedulesAllFacilities;
              for (final f in facilities) {
                if (f.id == value) return f.name;
              }
              return l10n.schedulesAllFacilities;
            },
            children: [
              FSelectItem<String?>(
                title: Text(l10n.schedulesAllFacilities),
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
        prefix: const Icon(RemixIcons.refresh_line, size: 16),
        child: Text(l10n.schedulesRetryFacilities),
      ),
    );
  }
}
