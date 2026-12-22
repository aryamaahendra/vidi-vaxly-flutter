import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/posyandu_schedule_detail.dart';
import '../../../../shared/models/schedule_staff.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Header card displaying facility, date, status, notes, assigned staff, and progress metrics.
class ScheduleHeaderCard extends StatelessWidget {
  const ScheduleHeaderCard({super.key, required this.detail});

  final PosyanduScheduleDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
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
                      style: AppTheme.displayTextStyle(context, fontSize: 20),
                    ),
                    if (detail.facilityCode != null ||
                        detail.wilayahName != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [
                          if (detail.facilityCode != null) detail.facilityCode,
                          if (detail.wilayahName != null) detail.wilayahName,
                        ].join(' • '),
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                    if (detail.facilityAddress != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail.facilityAddress!,
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: const FDivider(),
          ),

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
                    RemixIcons.calendar_line,
                    size: 18,
                    color: tokens.tealDeep,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    detail.scheduledDate != null
                        ? formatUtcDate(detail.scheduledDate!, l10n: l10n)
                        : l10n.schedulesDateUnavailable,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(RemixIcons.time_line, size: 18, color: tokens.tealDeep),
                  const SizedBox(width: 8),
                  Text(
                    detail.formattedTime,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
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
              Icon(RemixIcons.group_line, size: 18, color: tokens.tealDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.schedulesStaffLabel(
                    formatAssignedStaff(detail.staff, l10n: l10n),
                  ),
                  style: typography.body.sm,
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
                color: tokens.paperAlt,
                borderRadius: BorderRadius.circular(tokens.innerRadius),
              ),
              child: Text(
                detail.notes!,
                style: typography.body.sm.copyWith(
                  fontStyle: FontStyle.italic,
                  color: tokens.ink,
                ),
              ),
            ),
          ],

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: const FDivider(),
          ),

          // Attendance Progress & Suggested Doses
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.spaceAround,
            children: [
              _ProgressMetric(
                label: l10n.scheduleDetailChildrenServed,
                value:
                    '${detail.servedChildrenCount} / ${detail.eligibleChildrenCount}',
                icon: RemixIcons.user_follow_line,
              ),
              _ProgressMetric(
                label: l10n.scheduleDetailTotalDoses,
                value: '${detail.totalSuggestedDoses}',
                icon: RemixIcons.syringe_line,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: tokens.tealDeep),
            const SizedBox(width: 6),
            Text(
              value,
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: tokens.tealDeep,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: typography.body.xs.copyWith(color: tokens.inkMuted)),
      ],
    );
  }
}
