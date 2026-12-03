import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';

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
    final tokens = context.visualTokens;

    if (hasNoFacilitiesAssigned) {
      return const AppAlertBanner(
        key: Key('zero_facility_guard_banner'),
        tone: AppAlertTone.warning,
        title: 'No Assigned Facilities',
        message: 'No assigned facilities. Please contact an administrator to assign a facility to your account.',
      );
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.hospital, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Encounter Facility',
                  style: context.theme.typography.display.xs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FSelect<String>(
            key: const Key('facility_dropdown'),
            label: const Text('Health Facility *'),
            hint: 'Select a facility',
            control: FSelectControl.lifted(
              value: selectedFacilityId,
              onChange: onFacilityChanged,
            ),
            items: {
              for (final f in facilities)
                '${f.name} (${f.type.name.toUpperCase()})': f.id,
            },
            validator: (val) =>
                val == null || val.isEmpty ? 'Please select a facility' : null,
          ),
        ],
      ),
    );
  }
}
