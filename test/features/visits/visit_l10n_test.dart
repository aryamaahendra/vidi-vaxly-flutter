import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/visits/presentation/providers/visits_providers.dart';
import 'package:my_app/features/visits/presentation/views/edit_visit_draft_screen.dart';
import 'package:my_app/features/visits/presentation/views/new_visit_screen.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_list_item.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/child_providers.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';

import '../../helpers/fake_catalogs_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_immunization_status_repository.dart';
import '../../helpers/fake_visits_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _TestSessionNotifier extends SessionNotifier {
  _TestSessionNotifier(this.initialState);
  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now();
  final testChild = ChildDetail(
    id: 'ch_test_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(now.year - 1, now.month, now.day),
    sex: ChildSex.male,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    placeOfBirth: 'Bogor',
    guardians: const [],
  );

  const testFacilities = [
    Facility(
      id: 'fac_kabobona',
      name: 'Posyandu Kabobona',
      type: FacilityType.posyandu,
      wilayahId: 'wil_kabobona',
      active: true,
    ),
  ];

  final testVaccines = [
    const Vaccine(
      id: 'vac_bcg',
      name: 'BCG',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_bcg_1',
          vaccineId: 'vac_bcg',
          doseNumber: 1,
          recommendedAgeMonths: 0,
          active: true,
        ),
      ],
    ),
    const Vaccine(
      id: 'vac_polio',
      name: 'Polio (bOPV)',
      active: true,
      doses: [
        VaccineDoseSchedule(
          id: 'vds_polio_1',
          vaccineId: 'vac_polio',
          doseNumber: 1,
          recommendedAgeMonths: 1,
          active: true,
        ),
      ],
    ),
  ];

  const testReactionTypes = [
    ReactionType(
      id: 'rt_fever',
      name: 'Demam Ringan',
      description: 'Suhu 37.5-38.5 C',
      active: true,
    ),
  ];

  final testCatalogs = Catalogs(
    vaccines: testVaccines,
    reactionTypes: testReactionTypes,
  );

  final testStatus = ImmunizationStatus(
    childId: 'ch_test_1',
    childOverallStatus: ChildOverallStatus.overdue,
    overdueDoses: [
      DoseStatusResult(
        vaccineId: 'vac_bcg',
        vaccineName: 'BCG',
        doseNumber: 1,
        status: DoseStatus.overdue,
        recommendedAgeMonths: 0,
        dueDate: DateTime(2023, 7, 1),
      ),
    ],
    nextDueDoses: [
      DoseStatusResult(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio (bOPV)',
        doseNumber: 1,
        status: DoseStatus.notYetDue,
        recommendedAgeMonths: 1,
        dueDate: DateTime(2023, 7, 15),
      ),
    ],
  );

  const testUser = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Nurlina',
    email: 'bidan@example.com',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_kabobona',
        name: 'Posyandu Kabobona',
        type: FacilityType.posyandu,
        wilayahId: 'wil_kabobona',
      ),
    ],
  );

  Widget buildNewVisit({
    required Locale locale,
    required FakeVisitsRepository fakeVisitsRepo,
  }) {
    return ForuiTestWrapper(
      locale: locale,
      overrides: [
        sessionProvider.overrideWith(
          () => _TestSessionNotifier(const SessionAuthenticated(testUser)),
        ),
        visitsRepositoryProvider.overrideWithValue(fakeVisitsRepo),
        childrenRepositoryProvider.overrideWithValue(
          FakeChildrenRepository(
            childDetail: testChild,
            barcodeSvg: '<svg/>',
            qrCodeSvg: '<svg/>',
          ),
        ),
        facilityRepositoryProvider.overrideWithValue(
          FakeFacilityRepository(myFacilities: testFacilities),
        ),
        immunizationStatusRepositoryProvider.overrideWithValue(
          FakeImmunizationStatusRepository(status: testStatus),
        ),
        catalogsRepositoryProvider.overrideWithValue(
          FakeCatalogsRepository(catalogs: testCatalogs),
        ),
      ],
      child: const NewVisitScreen(childId: 'ch_test_1'),
    );
  }

  group('NewVisitScreen localization (en & id)', () {
    testWidgets(
      'renders all sections, growth units, KIPI acronym, and commit dialog in Indonesian',
      (tester) async {
        final visitsRepo = FakeVisitsRepository();

        await tester.pumpWidget(
          buildNewVisit(locale: const Locale('id'), fakeVisitsRepo: visitsRepo),
        );
        await tester.pumpAndSettle();

        // Header & patient context
        expect(find.text('Catat Kunjungan Klinis'), findsOneWidget);
        expect(find.text('Muhammad Rizky'), findsOneWidget);
        expect(find.text('Kabobona'), findsOneWidget);
        expect(find.textContaining('Laki-laki'), findsOneWidget);

        // Facility selector
        expect(find.text('Fasilitas Kunjungan'), findsOneWidget);
        expect(find.text('Fasilitas Kesehatan *'), findsOneWidget);
        expect(find.text('Posyandu Kabobona (POSYANDU)'), findsOneWidget);

        // Date & Vitals
        expect(find.text('Tanggal Kunjungan & Tanda Vital'), findsOneWidget);
        expect(find.text('Tanggal Kunjungan *'), findsOneWidget);
        expect(find.text('Suhu (°C, Opsional)'), findsOneWidget);
        expect(
          find.text('Tanggal kunjungan diperkirakan / perkiraan'),
          findsOneWidget,
        );

        // Immunizations checklist
        expect(find.text('Imunisasi'), findsOneWidget);
        expect(find.text('0 dipilih'), findsOneWidget);
        expect(find.text('BCG · Dosis 1'), findsOneWidget);
        expect(find.text('Polio (bOPV) · Dosis 1'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('Jatuh Tempo'), findsOneWidget);
        expect(find.text('Tambah Vaksin Lainnya'), findsOneWidget);

        // Growth Measurement (toggle on)
        expect(find.text('Pengukuran Pertumbuhan'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('growth_measurement_switch')),
        );
        await tester.tap(find.byKey(const Key('growth_measurement_switch')));
        await tester.pumpAndSettle();

        expect(find.text('Berat (kg) *'), findsOneWidget);
        expect(find.text('Tinggi (cm) *'), findsOneWidget);
        expect(find.text('Lingkar Kepala (cm, Opsional)'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('growth_weight_field')),
          '8.5',
        );
        await tester.enterText(
          find.byKey(const Key('growth_height_field')),
          '72.0',
        );
        await tester.enterText(
          find.byKey(const Key('growth_head_circumference_field')),
          '44.0',
        );

        // KIPI Reporting (toggle on, keeps KIPI acronym)
        expect(find.text('Laporan KIPI (Kejadian Ikutan)'), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const Key('kipi_reporting_switch')),
        );
        await tester.tap(find.byKey(const Key('kipi_reporting_switch')));
        await tester.pumpAndSettle();

        // Summary footer
        expect(find.text('Simpan & Finalisasi Kunjungan'), findsOneWidget);
        expect(find.text('Simpan sebagai Draf'), findsOneWidget);

        // Tap Commit to verify confirmation dialog in Indonesian
        await tester.ensureVisible(
          find.byKey(const Key('save_and_commit_button')),
        );
        await tester.tap(find.byKey(const Key('save_and_commit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Finalisasi Kunjungan Klinis?'), findsOneWidget);
        expect(find.text('Batal'), findsOneWidget);
        expect(find.text('Finalisasi Kunjungan'), findsOneWidget);

        // Confirm commit when repo fails -> localizeError (no raw backend string)
        visitsRepo.nextCreateError = const AppException(
          'RAW_VISIT_ERROR_DO_NOT_LEAK',
          code: AppErrorCode.networkError,
        );
        await tester.tap(find.byKey(const Key('confirm_commit_dialog_button')));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('RAW_VISIT_ERROR_DO_NOT_LEAK'),
          findsNothing,
        );
        expect(find.text('Pengiriman Gagal'), findsOneWidget);
        expect(
          find.text(
            'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('renders all sections and commit dialog in English', (
      tester,
    ) async {
      final visitsRepo = FakeVisitsRepository();

      await tester.pumpWidget(
        buildNewVisit(locale: const Locale('en'), fakeVisitsRepo: visitsRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Record Clinical Visit'), findsOneWidget);
      expect(find.text('Encounter Facility'), findsOneWidget);
      expect(find.text('Encounter Date & Vitals'), findsOneWidget);
      expect(find.text('Immunizations'), findsOneWidget);
      expect(find.text('0 selected'), findsOneWidget);
      expect(find.text('Growth Measurement'), findsOneWidget);
      expect(find.text('KIPI Report (Adverse Event)'), findsOneWidget);
      expect(find.text('Save & Commit Visit'), findsOneWidget);
      expect(find.text('Save as Draft'), findsOneWidget);
    });
  });

  group('EditVisitDraftScreen localization (en & id)', () {
    Widget buildEditVisit({
      required Locale locale,
      required FakeVisitsRepository fakeVisitsRepo,
      required String visitId,
    }) {
      return ForuiTestWrapper(
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _TestSessionNotifier(const SessionAuthenticated(testUser)),
          ),
          visitsRepositoryProvider.overrideWithValue(fakeVisitsRepo),
          childrenRepositoryProvider.overrideWithValue(
            FakeChildrenRepository(
              childDetail: testChild,
              barcodeSvg: '<svg/>',
              qrCodeSvg: '<svg/>',
            ),
          ),
          facilityRepositoryProvider.overrideWithValue(
            FakeFacilityRepository(myFacilities: testFacilities),
          ),
          immunizationStatusRepositoryProvider.overrideWithValue(
            FakeImmunizationStatusRepository(status: testStatus),
          ),
          catalogsRepositoryProvider.overrideWithValue(
            FakeCatalogsRepository(catalogs: testCatalogs),
          ),
        ],
        child: EditVisitDraftScreen(childId: 'ch_test_1', visitId: visitId),
      );
    }

    final draftVisit = Visit(
      id: 'vis_draft_1',
      childId: 'ch_test_1',
      facilityId: 'fac_kabobona',
      recordedById: 'usr_staff_1',
      recordedBy: const VisitUser(id: 'usr_staff_1', name: 'Bidan Nurlina'),
      recordedAt: DateTime.utc(2026, 5, 1),
      visitDate: DateTime.utc(2026, 5, 1),
      isDateEstimated: false,
      status: VisitStatus.uncommitted,
      active: true,
      createdAt: DateTime.utc(2026, 5, 1),
      updatedAt: DateTime.utc(2026, 5, 1),
      facility: const VisitFacility(
        id: 'fac_kabobona',
        name: 'Posyandu Kabobona',
      ),
      immunizations: [
        ImmunizationRecord(
          id: 'ir_1',
          visitId: 'vis_draft_1',
          vaccineId: 'vac_bcg',
          doseNumber: 1,
          vaccineNameSnapshot: 'BCG',
          lotBatch: 'LOT-XYZ',
          createdAt: DateTime.utc(2026, 5, 1),
          updatedAt: DateTime.utc(2026, 5, 1),
          vaccine: const ImmunizationVaccine(id: 'vac_bcg', name: 'BCG'),
        ),
      ],
      kipiReports: [
        KipiReport(
          id: 'kipi_1',
          visitId: 'vis_draft_1',
          immunizationRecordId: 'ir_1',
          reactionTypeId: 'rt_fever',
          reactionTypeNameSnapshot: 'Demam Ringan',
          notes: 'Demam ringan malam hari',
          createdAt: DateTime.utc(2026, 5, 1),
          updatedAt: DateTime.utc(2026, 5, 1),
          immunizationRecord: const KipiImmunizationRecordSummary(
            id: 'ir_1',
            doseNumber: 1,
            vaccineNameSnapshot: 'BCG',
          ),
          reactionType: const KipiReactionType(
            id: 'rt_fever',
            name: 'Demam Ringan',
          ),
        ),
      ],
    );

    final committedVisit = Visit(
      id: 'vis_committed_1',
      childId: 'ch_test_1',
      facilityId: 'fac_kabobona',
      recordedById: 'usr_staff_1',
      recordedBy: const VisitUser(id: 'usr_staff_1', name: 'Bidan Nurlina'),
      recordedAt: DateTime.utc(2026, 5, 1),
      visitDate: DateTime.utc(2026, 5, 1),
      isDateEstimated: false,
      status: VisitStatus.committed,
      active: true,
      createdAt: DateTime.utc(2026, 5, 1),
      updatedAt: DateTime.utc(2026, 5, 1),
      facility: const VisitFacility(
        id: 'fac_kabobona',
        name: 'Posyandu Kabobona',
      ),
    );

    testWidgets(
      'renders draft edit form and untranslated clinical data in Indonesian',
      (tester) async {
        final repo = FakeVisitsRepository(initialVisits: [draftVisit]);

        await tester.pumpWidget(
          buildEditVisit(
            locale: const Locale('id'),
            fakeVisitsRepo: repo,
            visitId: 'vis_draft_1',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ubah Draf Kunjungan'), findsOneWidget);
        expect(find.text('Fasilitas'), findsOneWidget);
        expect(find.text('Posyandu Kabobona'), findsOneWidget);
        expect(
          find.text('Dosis yang Direkomendasikan (per tanggal kunjungan)'),
          findsOneWidget,
        );
        expect(find.text('Imunisasi yang Diberikan'), findsOneWidget);
        expect(find.text('Laporan KIPI (Kejadian Ikutan)'), findsOneWidget);
        expect(find.text('Simpan Perubahan'), findsOneWidget);
        expect(find.text('Simpan & Finalisasi Kunjungan'), findsOneWidget);

        // Untranslated clinical values
        expect(find.text('BCG'), findsWidgets);
        expect(find.text('LOT-XYZ'), findsOneWidget);
        expect(find.text('Demam Ringan - Suhu 37.5-38.5 C'), findsOneWidget);
        expect(find.text('Demam ringan malam hari'), findsOneWidget);
      },
    );

    testWidgets('renders committed lock screen in Indonesian and English', (
      tester,
    ) async {
      final repo = FakeVisitsRepository(initialVisits: [committedVisit]);

      await tester.pumpWidget(
        buildEditVisit(
          locale: const Locale('id'),
          fakeVisitsRepo: repo,
          visitId: 'vis_committed_1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kunjungan Final Terkunci'), findsOneWidget);
      expect(find.text('Kembali ke Detail Anak'), findsOneWidget);

      await tester.pumpWidget(
        buildEditVisit(
          locale: const Locale('en'),
          fakeVisitsRepo: repo,
          visitId: 'vis_committed_1',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Committed Visit Locked'), findsOneWidget);
      expect(find.text('Return to Child Details'), findsOneWidget);
    });
  });
}
