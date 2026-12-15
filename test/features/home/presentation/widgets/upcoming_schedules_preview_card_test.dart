import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/home/presentation/widgets/upcoming_schedules_preview_card.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';

import '../../../../helpers/forui_test_wrapper.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildTestWidget({
    required AsyncValue<List<PosyanduScheduleListItem>> schedulesAsync,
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
            onRetry: onRetry,
            onViewAll: onViewAll,
            onScheduleTap: onScheduleTap,
          ),
        ),
      ),
    );
  }

  group('UpcomingSchedulesPreviewCard', () {
    testWidgets('renders loading state when async value is loading', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildTestWidget(schedulesAsync: const AsyncValue.loading()),
      );

      expect(find.byType(FCircularProgress), findsOneWidget);
      expect(find.text('Upcoming Posyandu Schedules'), findsOneWidget);
    });

    testWidgets('renders empty state when list is empty', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(schedulesAsync: const AsyncValue.data([])),
      );

      expect(find.text('Upcoming Posyandu Schedules'), findsOneWidget);
      expect(find.text('No Upcoming Schedules'), findsOneWidget);
      expect(
        find.text('No active or planned Posyandu sessions scheduled.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'renders schedule items with facility, date/time, badge and metrics',
      (tester) async {
        final sampleSchedules = [
          PosyanduScheduleListItem(
            id: 'sch_1',
            facilityId: 'fac_1',
            facilityName: 'Posyandu Melati',
            scheduledDate: DateTime.utc(2026, 11, 6),
            startTime: '08:00',
            endTime: '11:00',
            status: PosyanduScheduleStatus.today,
            wilayahName: 'Desa Kabobona',
            eligibleChildrenCount: 12,
            totalSuggestedDoses: 18,
          ),
          PosyanduScheduleListItem(
            id: 'sch_2',
            facilityId: 'fac_2',
            facilityName: 'Posyandu Mawar',
            scheduledDate: DateTime.utc(2026, 11, 10),
            startTime: '09:00',
            status: PosyanduScheduleStatus.upcoming,
            eligibleChildrenCount: 5,
            totalSuggestedDoses: 8,
          ),
        ];

        await tester.pumpWidget(
          buildTestWidget(schedulesAsync: AsyncValue.data(sampleSchedules)),
        );

        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Posyandu Mawar'), findsOneWidget);
        expect(find.text('Today'), findsOneWidget);
        expect(find.text('Upcoming'), findsOneWidget);
        expect(find.text('6 Nov 2026'), findsOneWidget);
        expect(find.text('10 Nov 2026'), findsOneWidget);
        expect(find.text('08:00 - 11:00'), findsOneWidget);
        expect(find.text('09:00'), findsOneWidget);
        expect(find.text('12 eligible children • 18 doses'), findsOneWidget);
        expect(find.text('5 eligible children • 8 doses'), findsOneWidget);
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

      expect(find.text('Upcoming Posyandu Schedules'), findsOneWidget);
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
          scheduledDate: DateTime.utc(2026, 11, 6),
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
