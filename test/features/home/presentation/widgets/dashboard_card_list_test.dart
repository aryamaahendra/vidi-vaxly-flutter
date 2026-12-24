import 'package:aldol/app/theme.dart';
import 'package:aldol/features/home/presentation/widgets/recent_children_preview_card.dart';
import 'package:aldol/features/home/presentation/widgets/top_overdue_preview_card.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/widgets/home_overdue_card.dart';
import 'package:aldol/shared/widgets/initials_avatar.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../helpers/forui_test_wrapper.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  final sampleChild1 = ChildListItem(
    id: 'ch_1',
    name: 'Ahmad Dahlan',
    medicalRecordId: 'IMN-2024-00001',
    dateOfBirth: DateTime(2023, 1, 15),
    sex: ChildSex.male,
    wilayah: const ChildWilayahSummary(
      id: 'wil_1',
      name: 'Desa Kabobona',
      code: '72.10.12.2011',
      level: 'DESA_KELURAHAN',
    ),
    latestGrowthMeasurement: ChildGrowthMeasurement(
      weightKg: 12.5,
      heightCm: 89,
      measuredAt: DateTime(2025, 2, 1),
    ),
    lastVisitDate: DateTime(2025, 2, 4),
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'ch_1',
      childOverallStatus: 'up_to_date',
      seriesCompletion: SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 4,
      ),
    ),
  );

  final sampleOverdueChild1 = OverdueChild(
    id: 'ch_ov_1',
    name: 'Budi Santoso',
    medicalRecordId: 'IMN-2024-00042',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_1',
    wilayahName: 'Desa Kabobona',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    daysOverdue: 25,
    guardians: const [
      OverdueGuardian(id: 'g1', name: 'Ayu', phone: '0812345678'),
    ],
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Hepatitis B',
        doseNumber: 3,
        dueDate: DateTime(2023, 9, 1),
        daysOverdue: 8,
      ),
      OverdueChildDose(
        vaccineName: 'Polio 2',
        doseNumber: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
  );

  testWidgets('Missing series and measurements show no invented progress', (
    tester,
  ) async {
    final child = ChildListItem(
      id: sampleChild1.id,
      name: sampleChild1.name,
      medicalRecordId: sampleChild1.medicalRecordId,
      dateOfBirth: sampleChild1.dateOfBirth,
      sex: sampleChild1.sex,
      wilayah: sampleChild1.wilayah,
    );
    await tester.pumpWidget(
      ForuiTestWrapper(
        locale: const Locale('en'),
        child: SingleChildScrollView(
          child: RecentChildrenPreviewCard(children: [child]),
        ),
      ),
    );
    expect(find.byType(FDeterminateProgress), findsNothing);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Unknown'), findsOneWidget);
    expect(find.textContaining('Switch layout'), findsNothing);
  });

  for (final width in [320, 400, 700, 1000, 1400]) {
    testWidgets('Overdue actions open in a sheet at $width', (tester) async {
      tester.view.physicalSize = Size(width.toDouble(), 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final narrow = width == 320;

      String? visited;
      await tester.pumpWidget(
        ForuiTestWrapper(
          colorTheme: narrow ? ColorThemeId.obsidian : ColorThemeId.sage,
          locale: Locale(narrow ? 'id' : 'en'),
          child: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(narrow ? 2 : 1)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TopOverduePreviewCard(
                    overdueChildren: [sampleOverdueChild1],
                    totalOverdueCount: 1,
                    onRecordVisit: (id) => visited = id,
                  ),
                  RecentChildrenPreviewCard(children: [sampleChild1]),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final child = find.byKey(const Key('child_card_ch_1'));
      expect(
        find.descendant(
          of: child,
          matching: find.byIcon(RemixIcons.arrow_right_s_line),
        ),
        findsNothing,
      );
      expect(find.textContaining(' (15/01/2023)'), findsOneWidget);
      expect(find.text('01/02/2025'), findsNothing);
      expect(find.text('04/02/2025'), findsOneWidget);
      expect(find.text('IMN-2024-00001'), findsOneWidget);
      expect(
        tester
            .widget<FDeterminateProgress>(find.byType(FDeterminateProgress))
            .value,
        0.8,
      );
      final bar = tester.getCenter(find.byType(FDeterminateProgress));
      final count = tester.getCenter(find.text('4/5'));
      if (narrow) {
        expect(bar.dy, greaterThan(count.dy));
      } else {
        final title = tester.getCenter(find.text('Vaccine series'));
        expect(bar.dx, inExclusiveRange(title.dx, count.dx));
        expect(bar.dy, closeTo(title.dy, 1));
        expect(bar.dy, closeTo(count.dy, 1));
        expect(tester.getSize(find.byType(FDeterminateProgress)).width, 64);
      }
      final dividers = find.descendant(
        of: child,
        matching: find.byType(FDivider),
      );
      expect(dividers, findsNWidgets(6));
      final cardRect = tester.getRect(child);
      final firstDividerRect = tester.getRect(dividers.first);
      expect(firstDividerRect.left, closeTo(cardRect.left + 1, 1));
      expect(firstDividerRect.right, closeTo(cardRect.right - 1, 1));
      expect(find.byType(InitialsAvatar), findsNWidgets(2));
      expect(find.textContaining('89.0 cm'), findsNothing);
      expect(find.textContaining('12.5 kg'), findsNothing);
      expect(find.byIcon(RemixIcons.arrow_right_s_line), findsNothing);
      final copy = find.byKey(const Key('copy_phone_ch_ov_1'));
      final visit = find.byKey(const Key('record_visit_ch_ov_1'));
      expect(copy, findsNothing);
      expect(visit, findsNothing);
      expect(find.text('Ayu'), findsOneWidget);
      await tester.tap(find.text('Budi Santoso'));
      await tester.pumpAndSettle();
      expect(copy, findsOneWidget);
      expect(find.text('Posyandu Mawar'), findsOneWidget);
      await tester.tap(visit);
      await tester.pumpAndSettle();
      expect(visited, 'ch_ov_1');
      expect(visit, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Only a matching recent child supplies a missing visit date', (
    tester,
  ) async {
    final matched = OverdueChild.fromJson({
      ...sampleOverdueChild1.toJson(),
      'id': sampleChild1.id,
    });
    await tester.pumpWidget(
      ForuiTestWrapper(
        locale: const Locale('en'),
        child: SingleChildScrollView(
          child: TopOverduePreviewCard(
            overdueChildren: [sampleOverdueChild1, matched],
            recentChildren: [sampleChild1],
            totalOverdueCount: 2,
          ),
        ),
      ),
    );
    expect(find.text('Feb 4, 2025'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    await tester.tap(find.text('Budi Santoso').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('record_visit_ch_ov_1')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('record_visit_ch_ov_1')), findsNothing);
  });

  for (final count in [1, 2, 3, 4, 7]) {
    testWidgets('Preview and full timeline for $count doses', (tester) async {
      final doses = [
        for (var i = 1; i <= count; i++)
          OverdueChildDose(
            vaccineName: 'Test $i',
            doseNumber: i,
            dueDate: DateTime(2025, 1, i),
          ),
      ];
      final child = OverdueChild(
        id: 'c',
        name: 'Budi',
        medicalRecordId: 'MR',
        dateOfBirth: DateTime(2024),
        sex: ChildSex.male,
        daysOverdue: 30,
        overdueDoses: doses,
      );
      var opened = false;
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('en'),
          child: SingleChildScrollView(
            child: HomeOverdueCard(
              child: child,
              lastVisit: DateTime(2025, 2, 4),
              onDetail: () => opened = true,
              onRecordVisit: () {},
            ),
          ),
        ),
      );
      Finder dose(int i) => find.textContaining('Test $i ');
      expect(find.text('Feb 4, 2025'), findsOneWidget);
      expect(dose(count), findsOneWidget);
      expect(dose(1), findsOneWidget);
      if (count > 1) {
        expect(
          tester.getTopLeft(dose(count)).dy,
          lessThan(tester.getTopLeft(dose(1)).dy),
        );
      }
      if (count == 3) expect(dose(2), findsOneWidget);
      if (count > 3) {
        expect(dose(2), findsNothing);
        expect(find.text('+${count - 2} more doses'), findsOneWidget);
      }
      await tester.tap(dose(count));
      await tester.pumpAndSettle();
      final timeline = find.descendant(
        of: find.byType(Scrollable).last,
        matching: find.textContaining('Test '),
      );
      expect(tester.widgetList<Text>(timeline).map((t) => t.data), [
        for (var i = count; i >= 1; i--) 'Test $i · Dose $i',
      ]);
      expect(doses.first.doseNumber, 1);
      await tester.tap(find.byKey(const Key('child_detail_c')));
      await tester.pumpAndSettle();
      expect(opened, isTrue);
    });
  }
}
