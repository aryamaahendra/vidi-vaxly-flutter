import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/children/data/models/child_detail.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_list_item.dart';
import 'package:aldol/features/children/presentation/providers/children_providers.dart';
import 'package:aldol/features/children/presentation/views/child_detail_screen.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/visit_providers.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/facility_repository.dart';
import 'package:aldol/shared/repositories/immunization_status_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_immunization_status_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/fake_visits_repository.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testUser = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Nurlina',
    email: 'bidan@posyandu.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
        wilayahId: 'wil_kabobona',
        active: true,
      ),
    ],
  );

  final testChild = ChildDetail(
    id: 'ch_test_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    contraindicationNotes: 'Severe allergic reaction to gelatin (neomycin)',
    disability: 'Cerebral palsy requiring specialized motor positioning',
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    placeOfBirth: 'Bogor',
    guardians: const [
      ChildGuardian(
        id: 'cg_test_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
        address: 'Jl. Melati No. 12',
      ),
    ],
  );

  final testStatus = ImmunizationStatus(
    childId: 'ch_test_1',
    childOverallStatus: ChildOverallStatus.overdue,
    seriesCompletion: const SeriesCompletion(
      isComplete: false,
      totalSeries: 5,
      completedSeries: 2,
    ),
    vaccines: [
      VaccineStatusResult(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio (bOPV)',
        totalDoses: 4,
        administeredDoses: 1,
        isComplete: false,
        doses: [
          DoseStatusResult(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio (bOPV)',
            doseNumber: 1,
            status: DoseStatus.administered,
            recommendedAgeMonths: 1,
            dueDate: DateTime(2023, 7, 15),
            administeredDate: DateTime(2023, 7, 16),
          ),
          DoseStatusResult(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio (bOPV)',
            doseNumber: 2,
            status: DoseStatus.overdue,
            recommendedAgeMonths: 2,
            dueDate: DateTime(2023, 8, 15),
          ),
        ],
      ),
    ],
    overdueDoses: [
      DoseStatusResult(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio (bOPV)',
        doseNumber: 2,
        status: DoseStatus.overdue,
        recommendedAgeMonths: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
    nextDueDoses: [
      DoseStatusResult(
        vaccineId: 'vac_dpt',
        vaccineName: 'DPT-HB-Hib',
        doseNumber: 1,
        status: DoseStatus.notYetDue,
        recommendedAgeMonths: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
  );

  final testVisits = [
    Visit(
      id: 'vis_committed_1',
      childId: 'ch_test_1',
      facilityId: 'fac_1',
      recordedById: 'usr_staff_1',
      status: VisitStatus.committed,
      visitDate: DateTime(2023, 7, 15),
      recordedAt: DateTime(2023, 7, 15),
      createdAt: DateTime(2023, 7, 15),
      updatedAt: DateTime(2023, 7, 15),
      active: true,
      temperature: 36.8,
      facility: const VisitFacility(id: 'fac_1', name: 'Posyandu Melati'),
      recordedBy: const VisitUser(id: 'usr_staff_1', name: 'Bidan Nurlina'),
      growthMeasurement: GrowthMeasurement(
        id: 'gm_1',
        visitId: 'vis_committed_1',
        weightKg: 4.5,
        heightCm: 55.0,
        headCircumferenceCm: 37.0,
        createdAt: DateTime(2023, 7, 15),
        updatedAt: DateTime(2023, 7, 15),
      ),
      immunizations: [
        ImmunizationRecord(
          id: 'ir_1',
          visitId: 'vis_committed_1',
          vaccineId: 'vac_polio',
          doseNumber: 1,
          vaccineNameSnapshot: 'Polio (bOPV)',
          lotBatch: 'LOT-POL-99',
          createdAt: DateTime(2023, 7, 15),
          updatedAt: DateTime(2023, 7, 15),
          vaccine: ImmunizationVaccine(id: 'vac_polio', name: 'Polio (bOPV)'),
        ),
      ],
      kipiReports: [
        KipiReport(
          id: 'kipi_1',
          visitId: 'vis_committed_1',
          immunizationRecordId: 'ir_1',
          reactionTypeId: 'rx_fever',
          reactionTypeNameSnapshot: 'Mild fever',
          notes: 'Temperature rose to 37.8C overnight',
          createdAt: DateTime(2023, 7, 15),
          updatedAt: DateTime(2023, 7, 15),
          reactionType: KipiReactionType(id: 'rx_fever', name: 'Mild fever'),
          immunizationRecord: KipiImmunizationRecordSummary(
            id: 'ir_1',
            vaccineNameSnapshot: 'Polio (bOPV)',
            doseNumber: 1,
          ),
        ),
      ],
    ),
    Visit(
      id: 'vis_draft_2',
      childId: 'ch_test_1',
      facilityId: 'fac_1',
      recordedById: 'usr_staff_1',
      status: VisitStatus.uncommitted,
      visitDate: DateTime(2023, 8, 15),
      recordedAt: DateTime(2023, 8, 15),
      createdAt: DateTime(2023, 8, 15),
      updatedAt: DateTime(2023, 8, 15),
      active: true,
      facility: const VisitFacility(id: 'fac_1', name: 'Posyandu Melati'),
      recordedBy: const VisitUser(id: 'usr_staff_1', name: 'Bidan Nurlina'),
      growthMeasurement: GrowthMeasurement(
        id: 'gm_2',
        visitId: 'vis_draft_2',
        weightKg: 5.2,
        heightCm: 59.0,
        headCircumferenceCm: 38.5,
        createdAt: DateTime(2023, 8, 15),
        updatedAt: DateTime(2023, 8, 15),
      ),
    ),
  ];

  Widget createSubject({
    required FakeChildrenRepository fakeChildrenRepo,
    required FakeVisitsRepository fakeVisitsRepo,
    required FakeImmunizationStatusRepository fakeImmRepo,
    required FakeFacilityRepository fakeFacilityRepo,
    CurrentUser? currentUser = testUser,
  }) {
    return ProviderScope(
      overrides: [
        sessionProvider.overrideWith(
          () => TestSessionNotifier(
            currentUser != null
                ? SessionAuthenticated(currentUser)
                : const SessionUnauthenticated(),
          ),
        ),
        tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        childrenRepositoryProvider.overrideWithValue(fakeChildrenRepo),
        visitsRepositoryProvider.overrideWithValue(fakeVisitsRepo),
        immunizationStatusRepositoryProvider.overrideWithValue(fakeImmRepo),
        facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
      ],
      child: MaterialApp(
        home: FTheme(
          data: AppTheme.buildForui(ColorThemeId.sage),
          child: const FToaster(child: ChildDetailScreen(childId: 'ch_test_1')),
        ),
      ),
    );
  }

  group('ChildDetailScreen Layout & Responsive Switching', () {
    testWidgets('renders 1/3 + 2/3 split layout on expanded width (>=840px)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeChildrenRepo = FakeChildrenRepository(
        childDetail: testChild,
        barcodeSvg: '<svg><rect/></svg>',
        qrCodeSvg: '<svg><circle/></svg>',
      );
      final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
      final fakeImmRepo = FakeImmunizationStatusRepository(status: testStatus);
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('child_detail_split_layout')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('child_detail_stacked_layout')),
        findsNothing,
      );
    });

    testWidgets('renders stacked single column on compact width (<840px)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeChildrenRepo = FakeChildrenRepository(
        childDetail: testChild,
        barcodeSvg: '<svg><rect/></svg>',
        qrCodeSvg: '<svg><circle/></svg>',
      );
      final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
      final fakeImmRepo = FakeImmunizationStatusRepository(status: testStatus);
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('child_detail_stacked_layout')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('child_detail_split_layout')), findsNothing);
    });
  });

  group('Contraindication & Disability Warning Banners', () {
    testWidgets('renders warning banners when present on child', (
      tester,
    ) async {
      final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
      final fakeVisitsRepo = FakeVisitsRepository();
      final fakeImmRepo = FakeImmunizationStatusRepository(status: testStatus);
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('contraindication_alert_banner')),
        findsOneWidget,
      );
      expect(
        find.text('Severe allergic reaction to gelatin (neomycin)'),
        findsOneWidget,
      );

      expect(find.byKey(const Key('disability_alert_banner')), findsOneWidget);
      expect(
        find.text('Cerebral palsy requiring specialized motor positioning'),
        findsOneWidget,
      );
    });
  });

  group('KMS Card & Medical Record ID Copy', () {
    testWidgets('copies Medical Record ID to clipboard and shows snackbar', (
      tester,
    ) async {
      final fakeChildrenRepo = FakeChildrenRepository(
        childDetail: testChild,
        barcodeSvg: '<svg><rect/></svg>',
        qrCodeSvg: '<svg><circle/></svg>',
      );
      final fakeVisitsRepo = FakeVisitsRepository();
      final fakeImmRepo = FakeImmunizationStatusRepository();
      final fakeFacilityRepo = FakeFacilityRepository();

      String? clipboardData;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (
            methodCall,
          ) async {
            if (methodCall.method == 'Clipboard.setData') {
              final args = methodCall.arguments as Map<dynamic, dynamic>;
              clipboardData = args['text'] as String?;
              return null;
            }
            return null;
          });

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('kms_child_name')), findsOneWidget);
      expect(find.byKey(const Key('kms_child_mrid')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('copy_mrid_button')));
      await tester.tap(find.byKey(const Key('copy_mrid_button')));
      await tester.pump();

      expect(clipboardData, equals('IMN-2024-00042'));
      expect(
        find.text('Copied Medical Record ID to clipboard'),
        findsOneWidget,
      );
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });
  });

  group('Immunization Status Card Matrix & Callouts', () {
    testWidgets('renders overdue callout and schedule matrix', (tester) async {
      final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
      final fakeVisitsRepo = FakeVisitsRepository();
      final fakeImmRepo = FakeImmunizationStatusRepository(status: testStatus);
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('overdue_callout_banner')), findsOneWidget);
      expect(find.byKey(const Key('next_due_callout_banner')), findsOneWidget);
      expect(find.text('2/5 (40%)'), findsOneWidget);
      expect(find.text('Polio (bOPV)'), findsWidgets);
    });
  });

  group('Growth Measurement Card, Delta Table & Empty State', () {
    testWidgets(
      'renders latest tiles, chart, and delta table when measurements exist',
      (tester) async {
        final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
        final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
        final fakeImmRepo = FakeImmunizationStatusRepository();
        final fakeFacilityRepo = FakeFacilityRepository();

        await tester.pumpWidget(
          createSubject(
            fakeChildrenRepo: fakeChildrenRepo,
            fakeVisitsRepo: fakeVisitsRepo,
            fakeImmRepo: fakeImmRepo,
            fakeFacilityRepo: fakeFacilityRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('5.2 kg'), findsWidgets);
        expect(find.text('59.0 cm'), findsWidgets);
        expect(find.text('38.5 cm'), findsWidgets);
        expect(find.text('+0.7 kg'), findsWidgets);
        expect(find.text('+4.0 cm'), findsWidgets);
        expect(
          find.byKey(const Key('growth_trend_chart_canvas')),
          findsOneWidget,
        );
      },
    );

    testWidgets('renders empty state when no growth measurements exist', (
      tester,
    ) async {
      final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
      final fakeVisitsRepo = FakeVisitsRepository(initialVisits: const []);
      final fakeImmRepo = FakeImmunizationStatusRepository();
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No growth measurements recorded yet.'), findsOneWidget);
    });
  });

  group('Visit Timeline Card & Draft Commit Flow', () {
    testWidgets(
      'displays visits with badges, vaccines, KIPI, and commits draft with dialog',
      (tester) async {
        final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
        final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
        final fakeImmRepo = FakeImmunizationStatusRepository();
        final fakeFacilityRepo = FakeFacilityRepository();

        await tester.pumpWidget(
          createSubject(
            fakeChildrenRepo: fakeChildrenRepo,
            fakeVisitsRepo: fakeVisitsRepo,
            fakeImmRepo: fakeImmRepo,
            fakeFacilityRepo: fakeFacilityRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('COMMITTED'), findsWidgets);
        expect(find.text('DRAFT'), findsWidgets);
        expect(
          find.textContaining('Temperature rose to 37.8C overnight'),
          findsOneWidget,
        );

        final commitButton = find.byKey(
          const Key('commit_draft_button_vis_draft_2'),
        );
        expect(commitButton, findsOneWidget);

        await tester.tap(commitButton);
        await tester.pumpAndSettle();

        expect(find.text('Commit Clinical Visit?'), findsOneWidget);
        expect(
          find.text(
            'Once committed, this clinical visit becomes permanent and can no longer be edited.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('confirm_commit_draft_button')));
        await tester.pumpAndSettle();

        expect(fakeVisitsRepo.capturedCommitIds, contains('vis_draft_2'));
        expect(
          find.text('Visit committed and immunization status updated.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Staff 0-facility guard shows warning snackbar on Record Visit tap',
      (tester) async {
        final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
        final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
        final fakeImmRepo = FakeImmunizationStatusRepository();
        final fakeFacilityRepo = FakeFacilityRepository(
          myFacilities: [],
        ); // 0 facilities

        const zeroFacUser = CurrentUser(
          id: 'usr_staff_2',
          name: 'Worker With No Facilities',
          email: 'worker@posyandu.go.id',
          role: UserRole.staff,
          status: UserStatus.active,
          facilities: [],
        );

        await tester.pumpWidget(
          createSubject(
            fakeChildrenRepo: fakeChildrenRepo,
            fakeVisitsRepo: fakeVisitsRepo,
            fakeImmRepo: fakeImmRepo,
            fakeFacilityRepo: fakeFacilityRepo,
            currentUser: zeroFacUser,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('child_detail_record_visit_button')),
        );
        await tester.pump(const Duration(milliseconds: 200));

        expect(
          find.text(
            'Cannot record visit: staff account has 0 assigned facilities.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('Child Detail Edit Action Accessibility', () {
    testWidgets(
      'Edit Child action remains accessible for STAFF with disparate KECAMATAN vs DESA_KELURAHAN Wilayah IDs',
      (tester) async {
        final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
        final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
        final fakeImmRepo = FakeImmunizationStatusRepository();
        final fakeFacilityRepo = FakeFacilityRepository();

        const kecamatanStaffUser = CurrentUser(
          id: 'usr_staff_kecamatan',
          name: 'Puskesmas Staff',
          email: 'staff@puskesmas.go.id',
          role: UserRole.staff,
          status: UserStatus.active,
          facilities: [
            AssignedFacility(
              id: 'fac_puskesmas_1',
              name: 'Puskesmas Dolo',
              type: FacilityType.puskesmas,
              wilayahId: 'wil_kecamatan_dolo',
              active: true,
            ),
          ],
        );

        await tester.pumpWidget(
          createSubject(
            fakeChildrenRepo: fakeChildrenRepo,
            fakeVisitsRepo: fakeVisitsRepo,
            fakeImmRepo: fakeImmRepo,
            fakeFacilityRepo: fakeFacilityRepo,
            currentUser: kecamatanStaffUser,
          ),
        );
        await tester.pumpAndSettle();

        final editButtonFinder = find.byKey(
          const Key('child_detail_edit_button'),
        );
        expect(editButtonFinder, findsOneWidget);
        final iconButton = tester.widget<FTappable>(editButtonFinder);
        expect(iconButton.onPress, isNotNull);
      },
    );

    testWidgets('Edit Child action remains accessible for ADMIN users', (
      tester,
    ) async {
      final fakeChildrenRepo = FakeChildrenRepository(childDetail: testChild);
      final fakeVisitsRepo = FakeVisitsRepository(initialVisits: testVisits);
      final fakeImmRepo = FakeImmunizationStatusRepository();
      final fakeFacilityRepo = FakeFacilityRepository();

      const adminUser = CurrentUser(
        id: 'usr_admin_1',
        name: 'Super Admin',
        email: 'admin@dinkes.go.id',
        role: UserRole.admin,
        status: UserStatus.active,
        facilities: [],
      );

      await tester.pumpWidget(
        createSubject(
          fakeChildrenRepo: fakeChildrenRepo,
          fakeVisitsRepo: fakeVisitsRepo,
          fakeImmRepo: fakeImmRepo,
          fakeFacilityRepo: fakeFacilityRepo,
          currentUser: adminUser,
        ),
      );
      await tester.pumpAndSettle();

      final editButtonFinder = find.byKey(
        const Key('child_detail_edit_button'),
      );
      expect(editButtonFinder, findsOneWidget);
      final iconButton = tester.widget<FTappable>(editButtonFinder);
      expect(iconButton.onPress, isNotNull);
    });
  });
}
