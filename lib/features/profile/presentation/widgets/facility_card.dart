import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Card presenting a health facility assigned to the authenticated user.
class FacilityCard extends StatelessWidget {
  const FacilityCard({super.key, required this.facility});

  final AssignedFacility facility;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final wilayah = facility.wilayah;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tokens.skySoft,
              borderRadius: BorderRadius.circular(
                tokens.isSoft ? 12 : tokens.innerRadius,
              ),
              border: tokens.isSoft
                  ? null
                  : Border.all(color: tokens.borderColor, width: 1.25),
            ),
            child: Icon(
              facility.type == FacilityType.posyandu
                  ? Icons.home_work_outlined
                  : Icons.local_hospital_outlined,
              size: 19,
              color: tokens.skyText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        facility.name,
                        style: AppTheme.displayTextStyle(context, fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
                if (facility.address != null &&
                    facility.address!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: tokens.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          facility.address!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                if (wilayah != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.map_outlined,
                        size: 14,
                        color: tokens.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          wilayah.code.isNotEmpty
                              ? 'Wilayah: ${wilayah.name} (${wilayah.code})'
                              : 'Wilayah: ${wilayah.name}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
