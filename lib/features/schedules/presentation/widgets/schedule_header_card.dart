import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/posyandu_schedule_detail.dart';
import '../../../../shared/models/schedule_staff.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/child_summary_grid.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Session logistics header card using the Hero Progress Split layout:
/// facility logistics on top, tinted attendance & dose progress strip below.
class ScheduleHeaderCard extends StatelessWidget {
  const ScheduleHeaderCard({super.key, required this.detail});

  final PosyanduScheduleDetail detail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    final progress = detail.eligibleChildrenCount > 0
        ? (detail.servedChildrenCount / detail.eligibleChildrenCount).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final pct = (progress * 100).round();
    final facilityCode = detail.facilityCode?.trim();
    final wilayahName = detail.wilayahName?.trim();
    final facilityAddress = detail.facilityAddress?.trim();
    final subtitleParts = [
      if (facilityCode != null && facilityCode.isNotEmpty) facilityCode,
      if (wilayahName != null && wilayahName.isNotEmpty) wilayahName,
    ];
    final hairline = FDivider(
      style: .delta(
        color: tokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: facility identity + status badge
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
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitleParts.join(' • '),
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                    if (facilityAddress != null &&
                        facilityAddress.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        facilityAddress,
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge.fromStatus(detail.status.name, compact: true),
            ],
          ),
          const SizedBox(height: 14),

          // Date & Time pair
          ChildSummaryPair(
            _IconMetric(
              icon: RemixIcons.calendar_line,
              text: detail.scheduledDate != null
                  ? formatUtcDate(detail.scheduledDate!, l10n: l10n)
                  : l10n.schedulesDateUnavailable,
            ),
            _IconMetric(icon: RemixIcons.time_line, text: detail.formattedTime),
          ),

          // Assigned staff (vertically centered with icon)
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(RemixIcons.group_line, size: 16, color: tokens.ink),
              ),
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
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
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

          const SizedBox(height: 14),
          hairline,
          const SizedBox(height: 14),

          // Summary metrics & progress bar on normal card background
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _HeroMetric(
                  label: l10n.scheduleDetailChildrenServed,
                  value:
                      '${detail.servedChildrenCount} / ${detail.eligibleChildrenCount}',
                  trailing: ' ($pct%)',
                ),
              ),
              const SizedBox(width: 12),
              _HeroMetric(
                label: l10n.scheduleDetailTotalDoses,
                value: '${detail.totalSuggestedDoses}',
                crossAxisAlignment: CrossAxisAlignment.end,
              ),
            ],
          ),
          const SizedBox(height: 10),
          FDeterminateProgress(value: progress),
        ],
      ),
    );
  }
}

class _IconMetric extends StatelessWidget {
  const _IconMetric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 16, color: tokens.ink)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    this.trailing,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final String label;
  final String value;
  final String? trailing;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              value,
              style: AppTheme.monoTextStyle(
                context,
                fontSize: typography.body.sm.fontSize,
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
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
