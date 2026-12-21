import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/features/children/data/models/child_detail.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_list_item.dart';
import 'package:aldol/features/children/presentation/providers/children_providers.dart';
import 'package:aldol/features/children/presentation/views/child_detail_screen.dart';
import 'package:aldol/features/children/presentation/views/fullscreen_kms_screen.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/visit_providers.dart';
import 'package:aldol/shared/repositories/facility_repository.dart';
import 'package:aldol/shared/repositories/immunization_status_repository.dart';

import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_immunization_status_repository.dart';
import '../../helpers/fake_visits_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _DetailSessionNotifier extends SessionNotifier {
  _DetailSessionNotifier(this._user);

  final CurrentUser _user;

  @override
  SessionState build() => SessionAuthenticated(_user);
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const staffUser = CurrentUser(
    id: 'staff-1',
    name: 'Bidan Siti',
    email: 'siti@posyandu.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac-1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
        wilayahId: 'wil-desa-1',
        active: true,
      ),
    ],
  );

  final detailChild = ChildDetail(
    id: 'ch_detail_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime.utc(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    contraindicationNotes: 'Severe allergic reaction to gelatin',
    disability: 'Requires motor positioning',
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    placeOfBirth: 'Bogor',
    guardians: const [
      ChildGuardian(
        id: 'cg_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
        address: 'Jl. Melati No. 12',
      ),
    ],
    createdAt: DateTime.utc(2024, 1, 1),
    updatedAt: DateTime.utc(2024, 1, 1),
  );

  final statusResponse = ImmunizationStatus(
    childId: 'ch_detail_1',
    childOverallStatus: ChildOverallStatus.overdue,
    seriesCompletion: const SeriesCompletion(
      completedSeries: 1,
      totalSeries: 2,
      isComplete: false,
    ),
    vaccines: [
      VaccineStatusResult(
        vaccineId: 'vac-bcg',
        vaccineName: 'BCG',
        totalDoses: 1,
        administeredDoses: 1,
        isComplete: true,
        doses: [
          DoseStatusResult(
            vaccineId: 'vac-bcg',
            vaccineName: 'BCG',
            doseNumber: 1,
            status: DoseStatus.administered,
            recommendedAgeMonths: 0,
            dueDate: DateTime.utc(2023, 7, 1),
          ),
        ],
      ),
    ],
    overdueDoses: [
      DoseStatusResult(
        vaccineId: 'vac-polio',
        vaccineName: 'Polio 2',
        doseNumber: 2,
        status: DoseStatus.overdue,
        recommendedAgeMonths: 2,
        dueDate: DateTime.utc(2026, 3, 1),
      ),
    ],
    nextDueDoses: const [],
  );

  final visits = [
    Visit(
      id: 'v-1',
      childId: 'ch_detail_1',
      facilityId: 'fac-1',
      recordedById: 'staff-1',
      visitDate: DateTime.utc(2026, 4, 10),
      recordedAt: DateTime.utc(2026, 4, 10),
      createdAt: DateTime.utc(2026, 4, 10),
      updatedAt: DateTime.utc(2026, 4, 10),
      status: VisitStatus.committed,
      active: true,
      facility: const VisitFacility(id: 'fac-1', name: 'Posyandu Melati'),
      recordedBy: const VisitUser(id: 'staff-1', name: 'Bidan Siti'),
      immunizations: const [],
      growthMeasurement: GrowthMeasurement(
        id: 'gm-1',
        visitId: 'v-1',
        weightKg: 8.5,
        heightCm: 72.4,
        headCircumferenceCm: 44.5,
        createdAt: DateTime.utc(2026, 4, 10),
        updatedAt: DateTime.utc(2026, 4, 10),
      ),
      kipiReports: const [],
    ),
  ];

  Widget buildDetail(Locale locale) {
    return ForuiTestWrapper(
      key: ValueKey('detail_${locale.languageCode}'),
      locale: locale,
      overrides: [
        sessionProvider.overrideWith(() => _DetailSessionNotifier(staffUser)),
        childrenRepositoryProvider.overrideWithValue(
          FakeChildrenRepository(childDetail: detailChild),
        ),
        immunizationStatusRepositoryProvider.overrideWithValue(
          FakeImmunizationStatusRepository(status: statusResponse),
        ),
        visitsRepositoryProvider.overrideWithValue(
          FakeVisitsRepository(initialVisits: visits),
        ),
        facilityRepositoryProvider.overrideWithValue(FakeFacilityRepository()),
      ],
      child: const ChildDetailScreen(childId: 'ch_detail_1'),
    );
  }

  Widget buildFullscreenKms(Locale locale, {bool shouldFail = false}) {
    return ForuiTestWrapper(
      key: ValueKey('kms_${locale.languageCode}_$shouldFail'),
      locale: locale,
      overrides: [
        sessionProvider.overrideWith(() => _DetailSessionNotifier(staffUser)),
        childrenRepositoryProvider.overrideWithValue(
          FakeChildrenRepository(
            childDetail: detailChild,
            shouldFail: shouldFail,
            failureException: const AppException(
              'Raw KMS backend error',
              code: AppErrorCode.notFound,
              rawCode: 'NOT_FOUND',
            ),
          ),
        ),
      ],
      child: const FullscreenKmsScreen(childId: 'ch_detail_1'),
    );
  }

  group('Child detail & Fullscreen KMS localization', () {
    testWidgets(
      'renders ChildDetailScreen in en and id preserving clinical data',
      (tester) async {
        tester.view.physicalSize = const Size(1100, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildDetail(const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Child Clinical Detail'), findsOneWidget);
        expect(find.text('KMS Identification Card'), findsOneWidget);
        expect(find.text('Download PNG'), findsOneWidget);
        expect(find.text('Date of Birth'), findsNWidgets(2));
        expect(find.text('Domicile Region'), findsOneWidget);
        expect(find.text('NIK'), findsNWidgets(2));
        expect(find.text('Guardians'), findsOneWidget);
        expect(find.text('(Mother)'), findsOneWidget);
        expect(find.text('Immunization Schedule'), findsOneWidget);
        expect(find.text('1 / 1 doses completed'), findsOneWidget);
        await tester.tap(find.text('1 / 1 doses completed'));
        await tester.pumpAndSettle();
        expect(find.text('Dose 1'), findsOneWidget);
        expect(find.text('Growth Trend & History'), findsOneWidget);
        expect(find.text('Weight (kg)'), findsOneWidget);
        expect(find.text('Height (cm)'), findsOneWidget);
        expect(find.text('Visit Timeline'), findsOneWidget);
        expect(find.text('COMMITTED'), findsOneWidget);
        expect(find.textContaining('HC 44.5 cm'), findsOneWidget);

        expect(find.text('Muhammad Rizky'), findsNWidgets(2));
        expect(find.text('IMN-2024-00042'), findsNWidgets(2));
        expect(find.text('Kabobona'), findsNWidgets(2));
        expect(find.text('Bogor'), findsNWidgets(2));
        expect(find.text('Siti Rahma'), findsOneWidget);
        expect(find.text('Jl. Melati No. 12'), findsOneWidget);
        expect(find.text('BCG'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('8.5 kg'), findsOneWidget);
        expect(find.text('72.4 cm'), findsOneWidget);

        await tester.pumpWidget(buildDetail(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Detail Klinis Anak'), findsOneWidget);
        expect(find.text('Kartu Identitas KMS'), findsOneWidget);
        expect(find.text('Unduh PNG'), findsOneWidget);
        expect(find.text('Tanggal Lahir'), findsNWidgets(2));
        expect(find.text('Wilayah Domisili'), findsOneWidget);
        expect(find.text('NIK'), findsNWidgets(2));
        expect(find.text('Wali'), findsNWidgets(2));
        expect(find.text('(Ibu)'), findsOneWidget);
        expect(find.text('Jadwal Imunisasi'), findsOneWidget);
        expect(find.text('1 / 1 dosis selesai'), findsOneWidget);
        await tester.tap(find.text('1 / 1 dosis selesai'));
        await tester.pumpAndSettle();
        expect(find.text('Dosis 1'), findsOneWidget);
        expect(find.text('Tren & Riwayat Pertumbuhan'), findsOneWidget);
        expect(find.text('Berat (kg)'), findsOneWidget);
        expect(find.text('Tinggi (cm)'), findsOneWidget);
        expect(find.text('Linimasa Kunjungan'), findsOneWidget);
        expect(find.text('TERCATAT'), findsOneWidget);
        expect(find.textContaining('LK 44.5 cm'), findsOneWidget);
        expect(find.textContaining('HC 44.5 cm'), findsNothing);

        expect(find.text('Muhammad Rizky'), findsNWidgets(2));
        expect(find.text('IMN-2024-00042'), findsNWidgets(2));
        expect(find.text('Kabobona'), findsNWidgets(2));
        expect(find.text('Siti Rahma'), findsOneWidget);
        expect(find.text('BCG'), findsOneWidget);
        expect(find.text('8.5 kg'), findsOneWidget);
        expect(find.text('72.4 cm'), findsOneWidget);
      },
    );

    testWidgets(
      'renders FullscreenKmsScreen in en and id with localized error',
      (tester) async {
        await tester.pumpWidget(buildFullscreenKms(const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('KMS Card Scanner View'), findsOneWidget);
        expect(find.text('Muhammad Rizky'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);

        await tester.pumpWidget(buildFullscreenKms(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Tampilan Pemindai Kartu KMS'), findsOneWidget);
        expect(find.text('Muhammad Rizky'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);

        await tester.pumpWidget(
          buildFullscreenKms(const Locale('id'), shouldFail: true),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gagal memuat kartu KMS'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.textContaining('Raw KMS backend error'), findsNothing);
      },
    );
  });
}
