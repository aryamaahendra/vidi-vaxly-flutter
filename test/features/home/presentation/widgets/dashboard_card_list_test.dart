import 'package:aldol/app/theme.dart';
import 'package:aldol/features/home/presentation/widgets/recent_children_preview_card.dart';
import 'package:aldol/features/home/presentation/widgets/top_overdue_preview_card.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/widgets/child_card_header.dart';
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
    expect(find.text('—'), findsNWidgets(4));
    expect(find.text('Unknown'), findsOneWidget);
    expect(find.textContaining('Switch layout'), findsNothing);
  });

  for (final width in [320, 400, 700, 1000, 1400]) {
    testWidgets('Only overdue layouts cycle at $width', (tester) async {
      tester.view.physicalSize = Size(width.toDouble(), 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final narrow = width == 320;
      final label = narrow ? 'Ubah tata letak' : 'Switch layout';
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
      expect(find.text('01/02/2025'), findsOneWidget);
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
      }
      for (final layout in ChildCardLayout.values) {
        final headers = tester
            .widgetList<ChildCardHeader>(find.byType(ChildCardHeader))
            .toList();
        expect(headers.first.layout, layout);
        expect(headers.last.layout, isNull);
        expect(headers.last.status, isNull);
        expect(find.byType(InitialsAvatar), findsNWidgets(2));
        expect(find.textContaining('89.0 cm'), findsOneWidget);
        expect(find.textContaining('12.5 kg'), findsOneWidget);
        expect(
          find.textContaining(narrow ? 'Jatuh Tempo:' : 'Due:'),
          findsNWidgets(2),
        );
        expect(find.textContaining(narrow ? '8h' : '8d'), findsOneWidget);
        expect(find.byKey(const Key('copy_phone_ch_ov_1')), findsOneWidget);
        expect(find.text('4/5'), findsOneWidget);
        expect(
          find.textContaining('Polio 2', findRichText: true),
          findsOneWidget,
        );

        visited = null;
        await tester.tap(find.byKey(const Key('record_visit_ch_ov_1')));
        expect(visited, 'ch_ov_1');
        await tester.tap(find.textContaining(label));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(find.text('$label 1/4'), findsOneWidget);
    });
  }
}
