import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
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
    final tokens = context.visualTokens;
    final dateString = schedule.formattedDate;
    final timeString = schedule.formattedTime;
    final staffNames = schedule.assignedStaffNames;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(
        tokens.isSoft ? 12 : tokens.innerRadius,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.divider)),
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
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                  Text(
                    timeString,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      color: tokens.inkMuted,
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
                        color: tokens.inkMuted,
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
                  color: tokens.inkMuted,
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
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
            ),
            // Total Suggested Doses
            Expanded(
              flex: 2,
              child: Text(
                '${schedule.totalSuggestedDoses}',
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
