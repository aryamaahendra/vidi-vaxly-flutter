import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_list_item.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/widgets/child_card.dart';
import 'package:my_app/shared/widgets/overdue_card.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  final sampleChild = ChildListItem(
    id: 'c1',
    name: 'Budi Santoso',
    medicalRecordId: 'IMN-2024-00042',
    dateOfBirth: DateTime(2025, 1, 1),
    sex: ChildSex.male,
    wilayah: const ChildWilayahSummary(
      id: 'w1',
      code: '72.10.01.2001',
      name: 'Desa Kabobona',
      level: 'DESA_KELURAHAN',
    ),
    latestGrowthMeasurement: const ChildGrowthMeasurement(
      weightKg: 8.5,
      heightCm: 72.4,
    ),
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'c1',
      childOverallStatus: 'overdue',
      seriesCompletion: SeriesCompletion(
        completedSeries: 3,
        totalSeries: 5,
        isComplete: false,
      ),
    ),
    isProvisional: true,
  );

  final sampleOverdue = OverdueChild(
    id: 'c1',
    name: 'Budi Santoso',
    medicalRecordId: 'IMN-2024-00042',
    dateOfBirth: DateTime(2025, 1, 1),
    sex: ChildSex.male,
    wilayahId: 'w1',
    wilayahName: 'Desa Kabobona',
    facilityName: 'Puskesmas Dolo',
    daysOverdue: 25,
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Pentabio',
        doseNumber: 3,
        dueDate: DateTime(2026, 1, 1),
        daysOverdue: 25,
      ),
    ],
    guardians: const [
      OverdueGuardian(
        id: 'g1',
        name: 'Siti Aminah',
        phone: '08123456789',
        relationship: 'MOTHER',
      ),
    ],
  );

  group('ChildCard localization', () {
    testWidgets(
      'localizes UI chrome in id while preserving child data & dot kg',
      (tester) async {
        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            child: SingleChildScrollView(
              child: ChildCard(child: sampleChild, onTap: () {}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sementara · Menunggu Sinkronisasi'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('Usia & JK'), findsOneWidget);
        expect(find.text('Dosis'), findsOneWidget);
        expect(find.text('Berat'), findsOneWidget);
        expect(find.text('Desa Kabobona · Tanpa wali'), findsOneWidget);
        expect(find.text('Belum ada kunjungan'), findsOneWidget);

        // Data & dot decimal kg preserved
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('8.5 kg'), findsOneWidget);
        expect(find.text('3/5'), findsOneWidget);
      },
    );
  });

  group('OverdueCard localization', () {
    testWidgets(
      'localizes UI chrome and relationship in id while preserving data',
      (tester) async {
        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            child: SingleChildScrollView(
              child: OverdueCard(
                child: sampleOverdue,
                onTap: () {},
                onRecordVisit: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('25h terlambat'), findsOneWidget);
        expect(find.text('Laki-laki'), findsOneWidget);
        expect(find.textContaining('Dosis terlambat: '), findsOneWidget);
        expect(find.textContaining('Pentabio 3 (25h)'), findsOneWidget);
        expect(find.text('Siti Aminah (Ibu)'), findsOneWidget);
        expect(find.text('Catat Kunjungan'), findsOneWidget);
        expect(find.text('Detail Anak'), findsOneWidget);

        // Clinical/admin data preserved
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);
        expect(find.text('Puskesmas Dolo · Desa Kabobona'), findsOneWidget);
      },
    );
  });
}
