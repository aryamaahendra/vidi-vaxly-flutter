import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/schedule_agenda_card.dart';
import '../../../../shared/widgets/schedule_empty_day_card.dart';
import '../../../../shared/widgets/schedule_line_calendar.dart';
import 'dashboard_section_header.dart';

/// Home Dashboard Posyandu Schedules section with a scrollable date strip.
///
/// Displays 5 equal-width day tiles per viewport starting from Today (styled
/// with Forui's [FLineCalendarStyle]), marks days that have at least one
/// schedule with a bottom-center dot, and shows only the schedules for the
/// active day sorted by start time.
class UpcomingSchedulesPreviewCard extends StatefulWidget {
  const UpcomingSchedulesPreviewCard({
    super.key,
    required this.schedulesAsync,
    this.today,
    this.onRetry,
    this.onViewAll,
    this.onScheduleTap,
  });

  final AsyncValue<List<PosyanduScheduleListItem>> schedulesAsync;

  /// Optional reference date for "today" (defaults to `DateTime.now()`).
  /// Useful for deterministic widget tests and previews.
  final DateTime? today;

  final VoidCallback? onRetry;
  final VoidCallback? onViewAll;
  final ValueChanged<String>? onScheduleTap;

  @override
  State<UpcomingSchedulesPreviewCard> createState() =>
      _UpcomingSchedulesPreviewCardState();
}

class _UpcomingSchedulesPreviewCardState
    extends State<UpcomingSchedulesPreviewCard> {
  static const int _visibleDayCount = 5;
  static const int _calendarWindowDays = 30;

  late DateTime _today;
  late DateTime _selectedDate;
  final ScrollController _calendarScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _today = toUtcMidnight(widget.today ?? DateTime.now());
    _selectedDate = _today;
  }

  @override
  void dispose() {
    _calendarScrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant UpcomingSchedulesPreviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextToday = toUtcMidnight(widget.today ?? DateTime.now());
    if (widget.today != oldWidget.today && nextToday != _today) {
      _today = nextToday;
      _selectedDate = _today;
    }
  }

  void _onDateSelected(DateTime date) {
    final normalized = toUtcMidnight(date);
    if (normalized == _selectedDate) return;
    setState(() => _selectedDate = normalized);
  }

  Set<DateTime> _scheduledDatesFrom(List<PosyanduScheduleListItem> schedules) {
    final dates = <DateTime>{};
    for (final s in schedules) {
      if (s.scheduledDate != null) {
        dates.add(toUtcMidnight(s.scheduledDate!));
      }
    }
    return dates;
  }

  DateTime? _findNextScheduledDate(Set<DateTime> scheduledDates) {
    final windowEnd = _today.add(const Duration(days: _calendarWindowDays));
    DateTime? nearest;
    for (final d in scheduledDates) {
      if (d.isAfter(_selectedDate) && !d.isAfter(windowEnd)) {
        if (nearest == null || d.isBefore(nearest)) {
          nearest = d;
        }
      }
    }
    return nearest;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final foruiLocalizations =
        FLocalizations.of(context) ?? FDefaultLocalizations();

    final loadedSchedules = widget.schedulesAsync.asData?.value ?? const [];
    final scheduledDates = _scheduledDatesFrom(loadedSchedules);
    final monthYearLabel = DateFormat.yMMMM(foruiLocalizations.localeName)
        .format(_selectedDate);
    final days = List<DateTime>.generate(
      _calendarWindowDays + 1,
      (i) => _today.add(Duration(days: i)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionHeader(
          title: l10n.homeUpcomingSchedulesTitle,
          buttonKey: const Key('view_all_schedules_button'),
          onViewAll: widget.onViewAll ?? () => context.push('/schedules'),
        ),
        const SizedBox(height: 12),
        // Scrollable calendar strip sized so 5 equal tiles fill the viewport.
        ScheduleLineCalendar(
          key: const Key('home_schedules_line_calendar'),
          controller: _calendarScrollController,
          visibleDayCount: _visibleDayCount,
          tileKeyPrefix: 'home_schedules_day_tile_',
          days: days,
          today: _today,
          selectedDate: _selectedDate,
          scheduledDates: scheduledDates,
          onSelect: _onDateSelected,
        ),
        const SizedBox(height: 12),
        // Centered light-weight month/year caption below the calendar strip
        Text(
          monthYearLabel,
          key: const Key('home_schedules_month_year'),
          textAlign: TextAlign.center,
          style: typography.body.xs.copyWith(
            color: tokens.inkMuted,
            fontWeight: FontWeight.w400,
          ),
        ),
        const SizedBox(height: 12),
        // Active-day schedule content driven by AsyncValue
        widget.schedulesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: Center(child: FCircularProgress()),
          ),
          error: (error, _) => _UpcomingSchedulesErrorView(
            error: error,
            onRetry: widget.onRetry,
          ),
          data: (schedules) {
            if (schedules.isEmpty) {
              return const _UpcomingSchedulesEmptyView();
            }

            final daySchedules =
                schedules
                    .where(
                      (s) =>
                          s.scheduledDate != null &&
                          toUtcMidnight(s.scheduledDate!) == _selectedDate,
                    )
                    .toList()
                  ..sort((a, b) => a.startTime.compareTo(b.startTime));

            if (daySchedules.isEmpty) {
              return ScheduleEmptyDayCard(
                cardKey: const Key('home_schedules_empty_day_card'),
                jumpButtonKey: const Key('home_schedules_jump_next_button'),
                selectedDate: _selectedDate,
                nextScheduledDate: _findNextScheduledDate(scheduledDates),
                onJumpToDate: _onDateSelected,
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final schedule in daySchedules)
                  ScheduleAgendaCard(
                    schedule: schedule,
                    cardKey: Key('upcoming_schedule_item_${schedule.id}'),
                    onTap: widget.onScheduleTap != null
                        ? () => widget.onScheduleTap!(schedule.id)
                        : null,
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

    return FCard(
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: tokens.paperAlt,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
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
