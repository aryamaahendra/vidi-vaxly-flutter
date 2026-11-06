import 'package:flutter/material.dart';

import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Table row view for a single Posyandu Schedule item on wide screens (>= 840px).
class ScheduleTableRow extends StatelessWidget {
  const ScheduleTableRow({super.key, required this.schedule, this.onTap});

  final PosyanduScheduleListItem schedule;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateString = schedule.formattedDate;
    final timeString = schedule.formattedTime;
    final staffNames = schedule.assignedStaffNames;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Row(
          children: [
            // Date & Time
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    dateString,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    timeString,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Facility & Wilayah
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    schedule.facilityName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (schedule.wilayahName != null)
                    Text(
                      schedule.wilayahName!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            // Status
            SizedBox(
              width: 100,
              child: Align(
                alignment: Alignment.centerLeft,
                child: StatusBadge.fromStatus(
                  schedule.status.toWire(),
                  compact: true,
                ),
              ),
            ),
            // Assigned Staff
            Expanded(
              flex: 3,
              child: Text(
                staffNames.isNotEmpty ? staffNames : '—',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Attendance
            Expanded(
              flex: 2,
              child: Text(
                '${schedule.servedChildrenCount}/${schedule.eligibleChildrenCount}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            // Total Suggested Doses
            Expanded(
              flex: 2,
              child: Text(
                '${schedule.totalSuggestedDoses}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
