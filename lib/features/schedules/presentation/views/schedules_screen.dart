import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/schedule_agenda_card.dart';
import '../../../../shared/widgets/schedule_empty_day_card.dart';
import '../../../../shared/widgets/schedule_line_calendar.dart';
import '../providers/schedules_providers.dart';

/// Posyandu Schedules screen (`/schedules`) with a -14/+14 day line calendar
/// and active-day agenda cards matching the Home dashboard schedule preview.
class SchedulesScreen extends ConsumerStatefulWidget {
  const SchedulesScreen({super.key, this.today});

  /// Optional reference date for "today" (defaults to `DateTime.now()`).
  /// Useful for deterministic widget tests.
  final DateTime? today;

  @override
  ConsumerState<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends ConsumerState<SchedulesScreen> {
  static const int _pastWindowDays = 14;
  static const int _futureWindowDays = 14;

  late DateTime _today;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _today = toUtcMidnight(widget.today ?? DateTime.now());
    _selectedDate = _today;
  }

  @override
  void didUpdateWidget(covariant SchedulesScreen oldWidget) {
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
    final windowEnd = _today.add(const Duration(days: _futureWindowDays));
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
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final foruiLocalizations =
        FLocalizations.of(context) ?? FDefaultLocalizations();
    final schedulesAsync = ref.watch(schedulesListProvider);

    final loadedSchedules = schedulesAsync.asData?.value ?? const [];
    final scheduledDates = _scheduledDatesFrom(loadedSchedules);
    final monthYearLabel = DateFormat.yMMMM(foruiLocalizations.localeName)
        .format(_selectedDate);
    final startDate = _today.subtract(const Duration(days: _pastWindowDays));
    final totalDays = _pastWindowDays + _futureWindowDays + 1;
    final days = List<DateTime>.generate(
      totalDays,
      (i) => startDate.add(Duration(days: i)),
    );
    final visibleDayCount = context.isCompact ? 5 : 7;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: FScaffold(
        childPad: false,
        header: FHeader.nested(
          title: Text(l10n.schedulesTitle),
          prefixes: [
            FHeaderAction.back(
              key: const Key('schedules_back_button'),
              onPress: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
            ),
          ],
          suffixes: [
            Semantics(
              label: l10n.commonRefresh,
              button: true,
              child: FHeaderAction(
                key: const Key('schedules_refresh_button'),
                icon: const Icon(RemixIcons.refresh_line),
                onPress: () => ref.invalidate(schedulesListProvider),
              ),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: 16,
            bottom: context.floatingDockBottomPadding,
          ),
          child: ContentConstraint(
            maxWidth: 1200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ScheduleLineCalendar(
                  key: const Key('schedules_line_calendar'),
                  visibleDayCount: visibleDayCount,
                  centerInitialDate: true,
                  tileKeyPrefix: 'schedules_day_tile_',
                  days: days,
                  today: _today,
                  selectedDate: _selectedDate,
                  scheduledDates: scheduledDates,
                  onSelect: _onDateSelected,
                ),
                const SizedBox(height: 12),
                Text(
                  monthYearLabel,
                  key: const Key('schedules_month_year'),
                  textAlign: TextAlign.center,
                  style: typography.body.xs.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 16),
                schedulesAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      key: Key('schedules_loading_indicator'),
                      child: FCircularProgress(),
                    ),
                  ),
                  error: (error, _) => AppAlertBanner(
                    key: const Key('schedules_error_state'),
                    tone: AppAlertTone.danger,
                    title: l10n.homeUpcomingSchedulesErrorTitle,
                    message: localizeError(error, l10n),
                    action: FButton(
                      key: const Key('schedules_retry_button'),
                      variant: .ghost,
                      onPress: () => ref.invalidate(schedulesListProvider),
                      prefix: const Icon(RemixIcons.refresh_line, size: 18),
                      child: Text(l10n.commonRetry),
                    ),
                  ),
                  data: (schedules) {
                    if (schedules.isEmpty) {
                      return const _SchedulesEmptyView();
                    }

                    final daySchedules =
                        schedules
                            .where(
                              (s) =>
                                  s.scheduledDate != null &&
                                  toUtcMidnight(s.scheduledDate!) ==
                                      _selectedDate,
                            )
                            .toList()
                          ..sort((a, b) => a.startTime.compareTo(b.startTime));

                    if (daySchedules.isEmpty) {
                      return ScheduleEmptyDayCard(
                        cardKey: const Key('schedules_empty_day_card'),
                        jumpButtonKey: const Key('schedules_jump_next_button'),
                        selectedDate: _selectedDate,
                        nextScheduledDate: _findNextScheduledDate(
                          scheduledDates,
                        ),
                        onJumpToDate: _onDateSelected,
                      );
                    }

                    return Column(
                      key: const Key('schedules_agenda_list'),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final schedule in daySchedules)
                          ScheduleAgendaCard(
                            schedule: schedule,
                            onTap: () =>
                                context.push('/schedules/${schedule.id}'),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SchedulesEmptyView extends StatelessWidget {
  const _SchedulesEmptyView();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return FCard(
      key: const Key('schedules_empty_state'),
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
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                RemixIcons.calendar_line,
                size: 40,
                color: tokens.inkMuted,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.schedulesEmptyTitle,
              textAlign: TextAlign.center,
              style: AppTheme.displayTextStyle(context, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.homeUpcomingSchedulesEmptyMessage,
              textAlign: TextAlign.center,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
