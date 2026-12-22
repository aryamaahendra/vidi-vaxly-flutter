import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Upcoming Posyandu Schedules preview card on the Home Dashboard.
///
/// Displays up to 5 active and upcoming Posyandu sessions (`TODAY` ordered ahead of `UPCOMING`),
/// with fault-isolated inline error and retry handling, "View All Schedules" navigation
/// to `/schedules`, and direct item tap-through to `/schedules/:id`.
class UpcomingSchedulesPreviewCard extends StatelessWidget {
  const UpcomingSchedulesPreviewCard({
    super.key,
    required this.schedulesAsync,
    this.onRetry,
    this.onViewAll,
    this.onScheduleTap,
  });

  final AsyncValue<List<PosyanduScheduleListItem>> schedulesAsync;
  final VoidCallback? onRetry;
  final VoidCallback? onViewAll;
  final ValueChanged<String>? onScheduleTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header (matches RecentChildrenPreviewCard)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                l10n.homeUpcomingSchedulesTitle,
                style: AppTheme.displayTextStyle(context, fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            FButton(
              key: const Key('view_all_schedules_button'),
              variant: .ghost,
              onPress: onViewAll ?? () => context.push('/schedules'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.commonViewAll,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: 16,
                    ).copyWith(fontWeight: FontWeight.normal),
                  ),
                  const SizedBox(width: 4),
                  const Icon(RemixIcons.arrow_right_line, size: 16),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Content driven by AsyncValue
        schedulesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: FCircularProgress()),
          ),
          error: (error, _) =>
              _UpcomingSchedulesErrorView(error: error, onRetry: onRetry),
          data: (schedules) {
            if (schedules.isEmpty) {
              return const _UpcomingSchedulesEmptyView();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final schedule in schedules)
                  _UpcomingScheduleCard(
                    schedule: schedule,
                    onScheduleTap: onScheduleTap,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _UpcomingSchedulesEmptyView extends StatelessWidget {
  const _UpcomingSchedulesEmptyView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.innerRadius),
      ),
      child: Column(
        children: [
          Icon(
            RemixIcons.calendar_check_line,
            size: 40,
            color: tokens.inkMuted,
          ),
          const SizedBox(height: 10),
          Text(
            l10n.homeUpcomingSchedulesEmptyTitle,
            style: AppTheme.displayTextStyle(context, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.homeUpcomingSchedulesEmptyMessage,
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _UpcomingSchedulesErrorView extends StatelessWidget {
  const _UpcomingSchedulesErrorView({
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return AppAlertBanner(
      tone: AppAlertTone.danger,
      title: l10n.homeUpcomingSchedulesErrorTitle,
      message: localizeError(error, l10n),
      action: FButton(
        key: const Key('upcoming_schedules_retry_button'),
        variant: .ghost,
        onPress: onRetry,
        prefix: const Icon(RemixIcons.refresh_line, size: 18),
        child: Text(l10n.commonRetry),
      ),
    );
  }
}

class _UpcomingScheduleCard extends StatelessWidget {
  const _UpcomingScheduleCard({
    required this.schedule,
    required this.onScheduleTap,
  });

  final PosyanduScheduleListItem schedule;
  final ValueChanged<String>? onScheduleTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final eligibleCount = schedule.eligibleChildrenCount;
    final servedCount = schedule.servedChildrenCount;
    final dosesCount = schedule.totalSuggestedDoses;
    final progress = eligibleCount > 0
        ? (servedCount / eligibleCount).clamp(0.0, 1.0)
        : 0.0;
    final pct = (progress * 100).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('upcoming_schedule_item_${schedule.id}'),
        onTap: () {
          if (onScheduleTap != null) {
            onScheduleTap!(schedule.id);
          } else {
            context.push('/schedules/${schedule.id}');
          }
        },
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final stackBadge = constraints.maxWidth < 300 * textScale;
                final headerDetails = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.facilityName,
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: typography.body.md.fontSize,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                RemixIcons.calendar_line,
                                size: 16,
                                color: tokens.inkMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              schedule.scheduledDate != null
                                  ? formatUtcDate(
                                      schedule.scheduledDate!,
                                      l10n: context.l10n,
                                    )
                                  : context.l10n.schedulesDateUnavailable,
                              style: AppTheme.monoTextStyle(
                                context,
                                fontSize: typography.body.xs.fontSize,
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                RemixIcons.time_line,
                                size: 16,
                                color: tokens.inkMuted,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              schedule.formattedTime,
                              style: AppTheme.monoTextStyle(
                                context,
                                fontSize: typography.body.xs.fontSize,
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                );
                final badge = StatusBadge.fromStatus(
                  schedule.status.toWire(),
                  compact: true,
                );

                if (stackBadge) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [headerDetails, const SizedBox(height: 8), badge],
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: headerDetails),
                    const SizedBox(width: 12),
                    badge,
                  ],
                );
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  context.l10n.homeScheduleEligibleAndDoses(
                    eligibleCount,
                    dosesCount,
                  ),
                  style: typography.body.xs2.copyWith(
                    color: tokens.tealDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$servedCount/$eligibleCount ($pct%)',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: typography.body.xs2.fontSize,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: FDeterminateProgress(value: progress),
            ),
          ],
        ),
      ),
    );
  }
}
