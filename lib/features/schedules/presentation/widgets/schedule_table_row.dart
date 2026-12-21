import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Table row view for a single Posyandu Schedule item when content width fits.
class ScheduleTableRow extends StatelessWidget {
  const ScheduleTableRow({super.key, required this.schedule, this.onTap});

  final PosyanduScheduleListItem schedule;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final dateString = schedule.scheduledDate != null
        ? formatUtcDate(schedule.scheduledDate!, l10n: l10n)
        : l10n.schedulesDateUnavailable;
    final timeString = schedule.formattedTime;
    final staffNames = formatAssignedStaff(schedule.staff, l10n: l10n);

    return FTappable(
      onPress: onTap,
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
                  if (timeString.isNotEmpty)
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
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (schedule.wilayahName != null)
                    Text(
                      schedule.wilayahName!,
                      style: typography.body.xs.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
            // Status
            Expanded(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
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
                staffNames,
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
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
