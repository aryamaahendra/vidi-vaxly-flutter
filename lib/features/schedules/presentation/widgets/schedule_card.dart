import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Card view for a single Posyandu Schedule item when content width is narrow.
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({super.key, required this.schedule, this.onTap});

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

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Facility & Status Badge
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.start,
              spacing: 8,
              runSpacing: 6,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.facilityName,
                      style: AppTheme.displayTextStyle(context, fontSize: 16),
                    ),
                    if (schedule.wilayahName != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        schedule.wilayahName!,
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                StatusBadge.fromStatus(schedule.status.toWire()),
              ],
            ),
            const SizedBox(height: 12),
            // Session Date & Time
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      RemixIcons.calendar_line,
                      size: 16,
                      color: tokens.tealDeep,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        dateString,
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
                if (timeString.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        RemixIcons.time_line,
                        size: 16,
                        color: tokens.inkMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          timeString,
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 13,
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(RemixIcons.group_line, size: 16, color: tokens.inkMuted),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.schedulesStaffLabel(staffNames),
                    style: typography.body.xs.copyWith(color: tokens.inkMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Metrics: Attendance & Doses
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.paperAlt,
                    borderRadius: BorderRadius.circular(tokens.badgeRadius),
                  ),
                  child: Text(
                    l10n.schedulesAttendanceValue(
                      schedule.servedChildrenCount,
                      schedule.eligibleChildrenCount,
                    ),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.paperAlt,
                    borderRadius: BorderRadius.circular(tokens.badgeRadius),
                  ),
                  child: Text(
                    l10n.schedulesDosesValue(schedule.totalSuggestedDoses),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
