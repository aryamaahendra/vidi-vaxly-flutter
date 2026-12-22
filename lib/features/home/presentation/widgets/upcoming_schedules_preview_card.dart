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
import 'dashboard_section_header.dart';
import 'home_schedule_item_card.dart';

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
        _EqualWidthCalendarStrip(
          key: const Key('home_schedules_line_calendar'),
          controller: _calendarScrollController,
          visibleDayCount: _visibleDayCount,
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
              return _EmptyDaySchedulesView(
                selectedDate: _selectedDate,
                nextScheduledDate: _findNextScheduledDate(scheduledDates),
                onJumpToDate: _onDateSelected,
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final schedule in daySchedules)
                  HomeScheduleItemCard(
                    schedule: schedule,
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

/// Scrollable horizontal row of equal-sized day tiles reusing
/// [FLineCalendarStyle] tokens so [visibleDayCount] days fill the viewport
/// width evenly on phone, tablet, and desktop while allowing horizontal scroll.
class _EqualWidthCalendarStrip extends StatelessWidget {
  const _EqualWidthCalendarStrip({
    super.key,
    required this.controller,
    required this.visibleDayCount,
    required this.days,
    required this.today,
    required this.selectedDate,
    required this.scheduledDates,
    required this.onSelect,
  });

  final ScrollController controller;
  final int visibleDayCount;
  final List<DateTime> days;
  final DateTime today;
  final DateTime selectedDate;
  final Set<DateTime> scheduledDates;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final style = context.theme.lineCalendarStyle;
    final tokens = context.visualTokens;
    final colors = context.theme.colors;
    final localizations = FLocalizations.of(context) ?? FDefaultLocalizations();

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = style.itemSpacing;
        final totalGaps = spacing * (visibleDayCount - 1);
        final tileWidth = ((constraints.maxWidth - totalGaps) / visibleDayCount)
            .clamp(0.0, double.infinity);

        return SingleChildScrollView(
          controller: controller,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < days.length; i++) ...[
                if (i > 0) SizedBox(width: spacing),
                SizedBox(
                  width: tileWidth,
                  child: _CalendarDayTile(
                    key: Key(
                      'home_schedules_day_tile_${days[i].year}_${days[i].month}_${days[i].day}',
                    ),
                    date: days[i],
                    isToday: days[i] == today,
                    isSelected: days[i] == selectedDate,
                    hasSchedules: scheduledDates.contains(days[i]),
                    style: style,
                    tokens: tokens,
                    colors: colors,
                    localizations: localizations,
                    onTap: () => onSelect(days[i]),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CalendarDayTile extends StatelessWidget {
  const _CalendarDayTile({
    super.key,
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.hasSchedules,
    required this.style,
    required this.tokens,
    required this.colors,
    required this.localizations,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final bool hasSchedules;
  final FLineCalendarStyle style;
  final AppVisualTokens tokens;
  final FColors colors;
  final FLocalizations localizations;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = DateFormat.yMMMMd(localizations.localeName).format(date);
    final semanticsLabel = isToday
        ? '$label, ${localizations.calendarTodaySemanticsLabel}'
        : label;

    return FTappable(
      style: style.tappableStyle,
      semanticsLabel: semanticsLabel,
      selected: isSelected,
      semanticsInMutuallyExclusiveGroup: true,
      excludeSemantics: true,
      onPress: onTap,
      builder: (context, tappableVariants, _) {
        final variants = <FLineCalendarItemVariant>{
          for (final variant in tappableVariants)
            variant as FLineCalendarItemVariant,
          if (isToday) FLineCalendarItemVariant.today,
        };

        return Stack(
          children: [
            DecoratedBox(
              decoration: style.decoration.resolve(variants),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        localizations.shortWeekDays[date.weekday % 7],
                        style: style.weekdayTextStyle.resolve(variants),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat.d(localizations.localeName).format(date),
                        style: style.dateTextStyle
                            .resolve(variants)
                            .copyWith(
                              fontSize:
                                  (style.dateTextStyle
                                          .resolve(variants)
                                          .fontSize ??
                                      14) +
                                  2,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (isToday)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: style.todayIndicatorColor.resolve(variants),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (hasSchedules)
              Positioned(
                bottom: 6,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primaryForeground
                          : tokens.tealDeep,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _EmptyDaySchedulesView extends StatelessWidget {
  const _EmptyDaySchedulesView({
    required this.selectedDate,
    required this.nextScheduledDate,
    required this.onJumpToDate,
  });

  final DateTime selectedDate;
  final DateTime? nextScheduledDate;
  final ValueChanged<DateTime> onJumpToDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final formattedSelected = formatUtcDate(selectedDate, l10n: l10n);

    return FCard(
      key: const Key('home_schedules_empty_day_card'),
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: tokens.paperAlt,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                RemixIcons.calendar_line,
                size: 32,
                color: tokens.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.homeSchedulesEmptyDayMessage(formattedSelected),
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
              textAlign: TextAlign.center,
            ),
            if (nextScheduledDate != null) ...[
              const SizedBox(height: 10),
              FButton(
                key: const Key('home_schedules_jump_next_button'),
                variant: .ghost,
                size: .sm,
                onPress: () => onJumpToDate(nextScheduledDate!),
                suffix: const Icon(RemixIcons.arrow_right_line, size: 16),
                child: Text(
                  l10n.homeSchedulesJumpToNext(
                    formatUtcDate(nextScheduledDate!, l10n: l10n),
                  ),
                ),
              ),
            ],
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
