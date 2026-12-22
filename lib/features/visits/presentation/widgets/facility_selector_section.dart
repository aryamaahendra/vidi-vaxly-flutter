import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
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
    final l10n = context.l10n;

    if (hasNoFacilitiesAssigned) {
      return AppAlertBanner(
        key: const Key('zero_facility_guard_banner'),
        tone: AppAlertTone.warning,
        title: l10n.profileNoFacilitiesTitle,
        message: l10n.homeNoFacilitiesMessage,
      );
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(RemixIcons.hospital_line, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitFacilitySectionTitle,
                  style: context.theme.typography.display.xs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FSelect<String>(
            key: const Key('facility_dropdown'),
            label: Text(l10n.visitFacilityLabel),
            hint: l10n.visitFacilityHint,
            control: FSelectControl.lifted(
              value: selectedFacilityId,
              onChange: onFacilityChanged,
            ),
            items: {
              for (final f in facilities)
                '${f.name} (${f.type.name.toUpperCase()})': f.id,
            },
            validator: (val) =>
                val == null || val.isEmpty ? l10n.visitFacilityRequired : null,
          ),
        ],
      ),
    );
  }
}
