import 'package:flutter/material.dart';

import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Card presenting a health facility assigned to the authenticated user.
class FacilityCard extends StatelessWidget {
  const FacilityCard({super.key, required this.facility});

  final AssignedFacility facility;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final wilayah = facility.wilayah;

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  facility.type == FacilityType.posyandu
                      ? Icons.home_work_outlined
                      : Icons.local_hospital_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    facility.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                StatusBadge(
                  label: facility.type.name.toUpperCase(),
                  type: StatusBadgeType.info,
                  compact: true,
                ),
              ],
            ),
            if (facility.code != null && facility.code!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Code: ${facility.code}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (facility.address != null && facility.address!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      facility.address!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (wilayah != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(
                    Icons.map_outlined,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      wilayah.code.isNotEmpty
                          ? 'Wilayah: ${wilayah.name} (${wilayah.code})'
                          : 'Wilayah: ${wilayah.name}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
