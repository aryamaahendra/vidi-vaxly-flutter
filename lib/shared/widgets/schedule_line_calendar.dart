import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';

/// Scrollable horizontal row of equal-sized day tiles reusing
/// [FLineCalendarStyle] tokens so [visibleDayCount] days fill the viewport
/// width evenly on phone, tablet, and desktop while allowing horizontal scroll.
///
/// Marks [today] with a top-right dot and days in [scheduledDates] with a
/// bottom-center dot.
class ScheduleLineCalendar extends StatefulWidget {
  const ScheduleLineCalendar({
    super.key,
    required this.days,
    required this.today,
    required this.selectedDate,
    required this.scheduledDates,
    required this.onSelect,
    this.visibleDayCount = 5,
    this.centerInitialDate = false,
    this.tileKeyPrefix = 'schedules_day_tile_',
    this.controller,
  });

  final List<DateTime> days;
  final DateTime today;
  final DateTime selectedDate;
  final Set<DateTime> scheduledDates;
  final ValueChanged<DateTime> onSelect;
  final int visibleDayCount;

  /// When true, scrolls on first layout so [selectedDate] is centered in the
  /// viewport (useful when [days] includes past dates before today).
  final bool centerInitialDate;

  /// Key prefix for individual day tiles (`'${tileKeyPrefix}YYYY_M_D'`).
  final String tileKeyPrefix;

  /// Optional external scroll controller; if omitted, an internal one is used.
  final ScrollController? controller;

  @override
  State<ScheduleLineCalendar> createState() => _ScheduleLineCalendarState();
}

class _ScheduleLineCalendarState extends State<ScheduleLineCalendar> {
  ScrollController? _internalController;
  bool _hasCenteredInitial = false;
  double _lastTileWidth = 0;
  double _lastSpacing = 0;

  ScrollController get _controller =>
      widget.controller ?? (_internalController ??= ScrollController());

  @override
  void dispose() {
    _internalController?.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant ScheduleLineCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedDate != oldWidget.selectedDate &&
        widget.centerInitialDate) {
      _scrollDateIntoCenter(widget.selectedDate, animate: true);
    }
  }

  void _scrollDateIntoCenter(DateTime target, {required bool animate}) {
    if (!_controller.hasClients || _lastTileWidth <= 0) return;
    final index = widget.days.indexOf(target);
    if (index < 0) return;

    final step = _lastTileWidth + _lastSpacing;
    final desired = (index - (widget.visibleDayCount - 1) / 2) * step;
    final maxScroll = _controller.position.maxScrollExtent;
    final clamped = desired.clamp(0.0, maxScroll);

    if (animate && !MediaQuery.disableAnimationsOf(context)) {
      _controller.animateTo(
        clamped,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      _controller.jumpTo(clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = context.theme.lineCalendarStyle;
    final tokens = context.visualTokens;
    final colors = context.theme.colors;
    final localizations = FLocalizations.of(context) ?? FDefaultLocalizations();

    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = style.itemSpacing;
        final totalGaps = spacing * (widget.visibleDayCount - 1);
        final tileWidth =
            ((constraints.maxWidth - totalGaps) / widget.visibleDayCount).clamp(
              0.0,
              double.infinity,
            );
        _lastTileWidth = tileWidth;
        _lastSpacing = spacing;

        if (widget.centerInitialDate && !_hasCenteredInitial && tileWidth > 0) {
          _hasCenteredInitial = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _scrollDateIntoCenter(widget.selectedDate, animate: false);
          });
        }

        return SingleChildScrollView(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < widget.days.length; i++) ...[
                if (i > 0) SizedBox(width: spacing),
                SizedBox(
                  width: tileWidth,
                  child: _CalendarDayTile(
                    key: Key(
                      '${widget.tileKeyPrefix}${widget.days[i].year}_${widget.days[i].month}_${widget.days[i].day}',
                    ),
                    date: widget.days[i],
                    isToday: widget.days[i] == widget.today,
                    isSelected: widget.days[i] == widget.selectedDate,
                    hasSchedules: widget.scheduledDates.contains(
                      widget.days[i],
                    ),
                    style: style,
                    tokens: tokens,
                    colors: colors,
                    localizations: localizations,
                    onTap: () => widget.onSelect(widget.days[i]),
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
