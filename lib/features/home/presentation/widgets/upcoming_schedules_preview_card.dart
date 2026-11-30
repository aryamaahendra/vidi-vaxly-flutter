import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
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
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    color: tokens.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Upcoming Posyandu Schedules',
                      style: AppTheme.displayTextStyle(context, fontSize: 16),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              TextButton(
                key: const Key('view_all_schedules_button'),
                onPressed: onViewAll ?? () => context.push('/schedules'),
                child: const Text('View All Schedules'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Content driven by AsyncValue
          schedulesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) =>
                _UpcomingSchedulesErrorView(error: error, onRetry: onRetry),
            data: (schedules) {
              if (schedules.isEmpty) {
                return const _UpcomingSchedulesEmptyView();
              }
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: schedules.length,
                separatorBuilder: (context, index) =>
                    Divider(height: 16, color: tokens.divider),
                itemBuilder: (context, index) {
                  final schedule = schedules[index];
                  return _UpcomingScheduleTile(
                    schedule: schedule,
                    onScheduleTap: onScheduleTap,
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _UpcomingSchedulesEmptyView extends StatelessWidget {
  const _UpcomingSchedulesEmptyView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 14 : tokens.innerRadius,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 40,
            color: tokens.inkMuted,
          ),
          const SizedBox(height: 10),
          Text(
            'No Upcoming Schedules',
            style: AppTheme.displayTextStyle(context, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'No active or planned Posyandu sessions scheduled.',
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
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
    final message = error is AppException
        ? (error as AppException).message
        : 'Failed to load upcoming Posyandu schedules.';

    return AppAlertBanner(
      tone: AppAlertTone.danger,
      title: 'Failed to load schedules',
      message: message,
      action: TextButton.icon(
        key: const Key('upcoming_schedules_retry_button'),
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        label: const Text('Retry'),
      ),
    );
  }
}

class _UpcomingScheduleTile extends StatelessWidget {
  const _UpcomingScheduleTile({
    required this.schedule,
    required this.onScheduleTap,
  });

  final PosyanduScheduleListItem schedule;
  final ValueChanged<String>? onScheduleTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final eligibleCount = schedule.eligibleChildrenCount;
    final servedCount = schedule.servedChildrenCount;
    final dosesCount = schedule.totalSuggestedDoses;
    final isToday = schedule.status == PosyanduScheduleStatus.today;
    final progress = eligibleCount > 0
        ? (servedCount / eligibleCount).clamp(0.0, 1.0)
        : 0.0;
    final pct = (progress * 100).round();

    return InkWell(
      key: Key('upcoming_schedule_item_${schedule.id}'),
      onTap: () {
        if (onScheduleTap != null) {
          onScheduleTap!(schedule.id);
        } else {
          context.push('/schedules/${schedule.id}');
        }
      },
      borderRadius: BorderRadius.circular(
        tokens.isSoft ? 12 : tokens.innerRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        schedule.facilityName,
                        style: AppTheme.displayTextStyle(context, fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 13,
                                color: tokens.inkMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                schedule.formattedDate,
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: 12,
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 13,
                                color: tokens.inkMuted,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                schedule.formattedTime,
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: 12,
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge.fromStatus(schedule.status.toWire(), compact: true),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '$eligibleCount eligible children • $dosesCount doses',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.isSoft
                          ? tokens.primarySoftText
                          : tokens.tealDeep,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$servedCount/$eligibleCount ($pct%)',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: tokens.divider,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isToday ? tokens.warnBar : tokens.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
