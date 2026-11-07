import 'package:flutter/material.dart';

import '../../../../shared/models/posyandu_schedule_detail.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Header card displaying facility, date, status, notes, assigned staff, and progress metrics.
class ScheduleHeaderCard extends StatelessWidget {
  const ScheduleHeaderCard({super.key, required this.detail});

  final PosyanduScheduleDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Facility name & status badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.facilityName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (detail.facilityCode != null ||
                          detail.wilayahName != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (detail.facilityCode != null)
                              detail.facilityCode,
                            if (detail.wilayahName != null) detail.wilayahName,
                          ].join(' • '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (detail.facilityAddress != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail.facilityAddress!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.fromStatus(detail.status.name),
              ],
            ),
            const Divider(height: 24),

            // Date & Time
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      detail.formattedDate,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      detail.formattedTime,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Assigned Staff
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.people_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Staff: ${detail.assignedStaffNames}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),

            // Notes if present
            if (detail.notes != null && detail.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  detail.notes!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],

            const Divider(height: 24),

            // Attendance Progress & Suggested Doses
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                ProgressMetric(
                  label: 'Children Served',
                  value:
                      '${detail.servedChildrenCount} / ${detail.eligibleChildrenCount}',
                  icon: Icons.how_to_reg_rounded,
                ),
                ProgressMetric(
                  label: 'Total Doses',
                  value: '${detail.totalSuggestedDoses}',
                  icon: Icons.vaccines_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProgressMetric extends StatelessWidget {
  const ProgressMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
