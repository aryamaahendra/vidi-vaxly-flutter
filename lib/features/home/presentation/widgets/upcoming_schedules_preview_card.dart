import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/models/posyandu_schedule.dart';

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
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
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
                      color: theme.colorScheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Upcoming Posyandu Schedules',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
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
                  separatorBuilder: (context, index) => Divider(
                    height: 16,
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: 0.4,
                    ),
                  ),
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
      ),
    );
  }
}

class _UpcomingSchedulesEmptyView extends StatelessWidget {
  const _UpcomingSchedulesEmptyView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 40,
            color: theme.colorScheme.outline,
          ),
          const SizedBox(height: 10),
          Text(
            'No Upcoming Schedules',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'No active or planned Posyandu sessions scheduled.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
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
    final theme = Theme.of(context);
    final message = error is AppException
        ? (error as AppException).message
        : 'Failed to load upcoming Posyandu schedules.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.error.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: theme.colorScheme.error,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Failed to load schedules',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('upcoming_schedules_retry_button'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ),
        ],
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
    final eligibleCount = schedule.eligibleChildrenCount;
    final dosesCount = schedule.totalSuggestedDoses;

    return InkWell(
      key: Key('upcoming_schedule_item_${schedule.id}'),
      onTap: () {
        if (onScheduleTap != null) {
          onScheduleTap!(schedule.id);
        } else {
          context.push('/schedules/${schedule.id}');
        }
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Facility name
                  Text(
                    schedule.facilityName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // Date and time wrap to prevent RenderFlex overflow on narrow widths
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            schedule.formattedDate,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            schedule.formattedTime,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  // Eligible children & doses metric
                  Text(
                    '$eligibleCount eligible children • $dosesCount doses',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // TODAY / UPCOMING status badge
            StatusBadge.fromStatus(schedule.status.toWire(), compact: true),
          ],
        ),
      ),
    );
  }
}
