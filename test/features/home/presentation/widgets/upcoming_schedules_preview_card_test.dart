import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:remixicon/remixicon.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/features/home/presentation/widgets/home_schedule_item_card.dart';
import 'package:aldol/features/home/presentation/widgets/upcoming_schedules_preview_card.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';

import '../../../../helpers/forui_test_wrapper.dart';

void main() {
  final referenceToday = DateTime.utc(2026, 11, 6);

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildTestWidget({
    required AsyncValue<List<PosyanduScheduleListItem>> schedulesAsync,
    DateTime? today,
    VoidCallback? onRetry,
    VoidCallback? onViewAll,
    ValueChanged<String>? onScheduleTap,
  }) {
    return ForuiTestWrapper(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: UpcomingSchedulesPreviewCard(
            schedulesAsync: schedulesAsync,
            today: today ?? referenceToday,
            onRetry: onRetry,
            onViewAll: onViewAll,
            onScheduleTap: onScheduleTap,
          ),
        ),
      ),
    );
  }

  group('UpcomingSchedulesPreviewCard', () {
    testWidgets(
      'renders scrollable calendar with 5 equal-width visible tiles and centered month/year below it while loading',
      (tester) async {
        await tester.pumpWidget(
          buildTestWidget(schedulesAsync: const AsyncValue.loading()),
        );
        await tester.pump();

        expect(find.byType(FCircularProgress), findsOneWidget);
        final calendarFinder = find.byKey(
          const Key('home_schedules_line_calendar'),
        );
        expect(calendarFinder, findsOneWidget);
        expect(find.text('Posyandu Schedules'), findsOneWidget);
        expect(find.text('November 2026'), findsOneWidget);

        // First 5 days are equal-width tiles sized to fill the viewport width.
        final dayTileKeys = [
          for (final day in [6, 7, 8, 9, 10])
            find.byKey(Key('home_schedules_day_tile_2026_11_$day')),
        ];
        for (final tile in dayTileKeys) {
          expect(tile, findsOneWidget);
        }

        final firstWidth = tester.getSize(dayTileKeys.first).width;
        for (var i = 1; i < dayTileKeys.length; i++) {
          expect(
            tester.getSize(dayTileKeys[i]).width,
            closeTo(firstWidth, 0.5),
          );
        }

        // Day 10's right edge aligns with the calendar strip's right edge.
        expect(
          tester.getTopRight(dayTileKeys.last).dx,
          closeTo(tester.getTopRight(calendarFinder).dx, 1.0),
        );

        // Calendar strip is horizontally scrollable to reveal day 11.
        await tester.drag(calendarFinder, const Offset(-300, 0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          tester
              .getTopLeft(
                find.byKey(const Key('home_schedules_day_tile_2026_11_11')),
              )
              .dx,
          lessThan(tester.getTopRight(calendarFinder).dx),
        );

        // Month & year sits below the calendar strip with spacing and is centered.
        final calendarBottom = tester.getBottomLeft(calendarFinder).dy;
        final monthText = tester.widget<Text>(find.text('November 2026'));
        expect(monthText.textAlign, TextAlign.center);
        final monthTop = tester.getTopLeft(find.text('November 2026')).dy;
        expect(monthTop - calendarBottom, greaterThanOrEqualTo(12));
      },
    );

    testWidgets('renders empty state when list is empty', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(schedulesAsync: const AsyncValue.data([])),
      );

      expect(find.text('Posyandu Schedules'), findsOneWidget);
      expect(
        find.byKey(const Key('home_schedules_line_calendar')),
        findsOneWidget,
      );
      expect(find.text('No Upcoming Schedules'), findsOneWidget);
      expect(
        find.text('No active or planned Posyandu sessions scheduled.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'shows only active-day schedules sorted by startTime with all vaccine chips and fill icons',
      (tester) async {
        final sampleSchedules = [
          PosyanduScheduleListItem(
            id: 'sch_today_late',
            facilityId: 'fac_2',
            facilityName: 'Posyandu Anggrek',
            wilayahName: 'Desa Mekarjaya',
            scheduledDate: referenceToday,
            startTime: '13:00',
            endTime: '15:00',
            status: PosyanduScheduleStatus.today,
            eligibleChildrenCount: 10,
            servedChildrenCount: 2,
            totalSuggestedDoses: 14,
          ),
          PosyanduScheduleListItem(
            id: 'sch_today_early',
            facilityId: 'fac_1',
            facilityName: 'Posyandu Melati',
            wilayahName: 'Desa Kabobona',
            scheduledDate: referenceToday,
            startTime: '08:00',
            endTime: '11:00',
            status: PosyanduScheduleStatus.today,
            eligibleChildrenCount: 12,
            servedChildrenCount: 6,
            totalSuggestedDoses: 18,
            vaccineSummary: const [
              ScheduleVaccineSummary(
                vaccineId: 'vac_1',
                vaccineName: 'BCG',
                totalSuggestedDoses: 3,
                pendingDoses: 1,
                administeredDoses: 2,
              ),
              ScheduleVaccineSummary(
                vaccineId: 'vac_2',
                vaccineName: 'Polio 1',
                totalSuggestedDoses: 5,
                pendingDoses: 2,
                administeredDoses: 3,
              ),
              ScheduleVaccineSummary(
                vaccineId: 'vac_3',
                vaccineName: 'DPT-HB-Hib 1',
                totalSuggestedDoses: 4,
                pendingDoses: 4,
                administeredDoses: 0,
              ),
              ScheduleVaccineSummary(
                vaccineId: 'vac_4',
                vaccineName: 'Campak Rubella',
                totalSuggestedDoses: 6,
                pendingDoses: 5,
                administeredDoses: 1,
              ),
            ],
          ),
          PosyanduScheduleListItem(
            id: 'sch_upcoming',
            facilityId: 'fac_3',
            facilityName: 'Posyandu Mawar',
            scheduledDate: DateTime.utc(2026, 11, 8),
            startTime: '09:00',
            status: PosyanduScheduleStatus.upcoming,
            eligibleChildrenCount: 5,
            totalSuggestedDoses: 8,
          ),
        ];

        await tester.pumpWidget(
          buildTestWidget(schedulesAsync: AsyncValue.data(sampleSchedules)),
        );
        await tester.pumpAndSettle();

        // Only today's 2 schedules are visible; upcoming day's schedule is hidden.
        expect(find.byType(HomeScheduleItemCard), findsNWidgets(2));
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Desa Kabobona'), findsOneWidget);
        expect(find.text('Posyandu Anggrek'), findsOneWidget);
        expect(find.text('Desa Mekarjaya'), findsOneWidget);
        expect(find.text('Posyandu Mawar'), findsNothing);

        // Sorted by startTime ascending (08:00 above 13:00).
        final earlyDy = tester.getTopLeft(find.text('Posyandu Melati')).dy;
        final lateDy = tester.getTopLeft(find.text('Posyandu Anggrek')).dy;
        expect(earlyDy, lessThan(lateDy));

        // Icons: hourglass_2_fill, map_pin_2_fill, calendar_check_fill; no trailing chevron.
        final hourglassIcons = tester
            .widgetList<Icon>(find.byIcon(RemixIcons.hourglass_2_fill))
            .toList();
        expect(hourglassIcons, hasLength(2));
        expect(find.byIcon(RemixIcons.map_pin_2_fill), findsNWidgets(2));
        expect(find.byIcon(RemixIcons.calendar_check_fill), findsNWidgets(2));
        expect(find.byIcon(RemixIcons.arrow_right_s_line), findsNothing);

        // Hourglass icon and bottom progress summary use dark ink color, not primary/teal.
        final summaryText = tester.widget<Text>(
          find.text('12 eligible children • 18 doses'),
        );
        final ratioText = tester.widget<Text>(find.text('6/12 (50%)'));
        expect(hourglassIcons.first.color, ratioText.style?.color);
        expect(summaryText.style?.color, ratioText.style?.color);

        // All 4 vaccine dose chips are shown without truncation.
        expect(find.text('BCG'), findsOneWidget);
        expect(find.text('2/3'), findsOneWidget);
        expect(find.text('Polio 1'), findsOneWidget);
        expect(find.text('3/5'), findsOneWidget);
        expect(find.text('DPT-HB-Hib 1'), findsOneWidget);
        expect(find.text('0/4'), findsOneWidget);
        expect(find.text('Campak Rubella'), findsOneWidget);
        expect(find.text('1/6'), findsOneWidget);

        // Time and metrics are rendered; redundant date is omitted.
        expect(find.text('08:00 – 11:00'), findsOneWidget);
        expect(find.text('13:00 – 15:00'), findsOneWidget);
        expect(find.text('6 Nov 2026'), findsNothing);
        expect(find.text('12 eligible children • 18 doses'), findsOneWidget);
        expect(find.text('6/12 (50%)'), findsOneWidget);
      },
    );

    testWidgets(
      'shows empty-day state with Next schedule jump button and navigates to that day',
      (tester) async {
        final sampleSchedules = [
          PosyanduScheduleListItem(
            id: 'sch_upcoming_1',
            facilityId: 'fac_3',
            facilityName: 'Posyandu Mawar',
            scheduledDate: DateTime.utc(2026, 11, 8),
            startTime: '09:00',
            status: PosyanduScheduleStatus.upcoming,
            eligibleChildrenCount: 5,
            totalSuggestedDoses: 8,
          ),
        ];

        await tester.pumpWidget(
          buildTestWidget(schedulesAsync: AsyncValue.data(sampleSchedules)),
        );
        await tester.pumpAndSettle();

        // Today (6 Nov) has no schedules -> empty-day card with jump button.
        expect(
          find.byKey(const Key('home_schedules_empty_day_card')),
          findsOneWidget,
        );
        expect(
          find.text('No Posyandu schedules on 6 Nov 2026'),
          findsOneWidget,
        );
        final jumpButton = find.byKey(
          const Key('home_schedules_jump_next_button'),
        );
        expect(jumpButton, findsOneWidget);
        expect(find.text('Next schedule (8 Nov 2026)'), findsOneWidget);

        // Tap jump button -> selects 8 Nov and displays Posyandu Mawar.
        await tester.tap(jumpButton);
        await tester.pumpAndSettle();

        expect(find.text('Posyandu Mawar'), findsOneWidget);
        expect(find.text('09:00'), findsOneWidget);
        expect(find.byIcon(RemixIcons.calendar_fill), findsOneWidget);
      },
    );

    testWidgets(
      'selecting another day on FLineCalendar switches active items',
      (tester) async {
        final sampleSchedules = [
          PosyanduScheduleListItem(
            id: 'sch_today',
            facilityId: 'fac_1',
            facilityName: 'Posyandu Melati',
            scheduledDate: referenceToday,
            startTime: '08:00',
            status: PosyanduScheduleStatus.today,
          ),
          PosyanduScheduleListItem(
            id: 'sch_tomorrow',
            facilityId: 'fac_2',
            facilityName: 'Posyandu Kenanga',
            scheduledDate: DateTime.utc(2026, 11, 7),
            startTime: '09:30',
            status: PosyanduScheduleStatus.upcoming,
          ),
        ];

        await tester.pumpWidget(
          buildTestWidget(schedulesAsync: AsyncValue.data(sampleSchedules)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Posyandu Kenanga'), findsNothing);

        // Tap day "7" in the line calendar strip.
        await tester.tap(find.text('7'));
        await tester.pumpAndSettle();

        expect(find.text('Posyandu Melati'), findsNothing);
        expect(find.text('Posyandu Kenanga'), findsOneWidget);
      },
    );

    testWidgets('renders inline error state with working retry callback', (
      tester,
    ) async {
      var retryCalled = false;
      const exception = AppException(
        'Failed to connect to server',
        code: AppErrorCode.networkError,
      );

      await tester.pumpWidget(
        buildTestWidget(
          schedulesAsync: const AsyncValue.error(exception, StackTrace.empty),
          onRetry: () => retryCalled = true,
        ),
      );

      expect(find.text('Posyandu Schedules'), findsOneWidget);
      expect(
        find.byKey(const Key('home_schedules_line_calendar')),
        findsOneWidget,
      );
      expect(find.text('Failed to load schedules'), findsOneWidget);
      expect(
        find.text(
          'No internet connection. Please check your network and try again.',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('upcoming_schedules_retry_button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const Key('upcoming_schedules_retry_button')),
      );
      await tester.pumpAndSettle();
      await tester.pump();

      expect(retryCalled, isTrue);
    });

    testWidgets(
      'triggers onViewAll callback when "View All Schedules" is tapped',
      (tester) async {
        var viewAllCalled = false;

        await tester.pumpWidget(
          buildTestWidget(
            schedulesAsync: const AsyncValue.data([]),
            onViewAll: () => viewAllCalled = true,
          ),
        );

        expect(
          find.byKey(const Key('view_all_schedules_button')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('view_all_schedules_button')));
        await tester.pumpAndSettle();

        expect(viewAllCalled, isTrue);
      },
    );

    testWidgets(
      'triggers onScheduleTap callback with schedule id when item is tapped',
      (tester) async {
        String? tappedId;
        final sampleSchedule = PosyanduScheduleListItem(
          id: 'sch_42',
          facilityId: 'fac_1',
          facilityName: 'Posyandu Melati',
          scheduledDate: referenceToday,
          startTime: '08:00',
          status: PosyanduScheduleStatus.today,
        );

        await tester.pumpWidget(
          buildTestWidget(
            schedulesAsync: AsyncValue.data([sampleSchedule]),
            onScheduleTap: (id) => tappedId = id,
          ),
        );

        final itemFinder = find.byKey(
          const Key('upcoming_schedule_item_sch_42'),
        );
        expect(itemFinder, findsOneWidget);

        await tester.tap(itemFinder);
        await tester.pumpAndSettle();

        expect(tappedId, 'sch_42');
      },
    );
  });
}
