import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/visits/presentation/providers/visits_providers.dart';
import 'package:my_app/features/visits/presentation/views/edit_visit_draft_screen.dart';
import 'package:my_app/features/visits/presentation/views/new_visit_screen.dart';
import 'package:my_app/features/visits/presentation/widgets/visit_date_and_vitals_section.dart';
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

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);
  final SessionState initialState;
  @override
  SessionState build() => initialState;
}

void main() {
  final testChild = ChildDetail(
    id: 'ch_test_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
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
    guardians: const [
      ChildGuardian(
        id: 'cg_test_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
      ),
    ],
  );

  const testFacilities = [
    Facility(
      id: 'fac_kabobona',
      name: 'Posyandu Kabobona',
      type: FacilityType.posyandu,
      wilayahId: 'wil_kabobona',
      active: true,
    ),
    Facility(
      id: 'fac_other',
      name: 'Posyandu Mawar',
      type: FacilityType.posyandu,
      wilayahId: 'wil_other',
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
        VaccineDoseSchedule(
          id: 'vds_polio_2',
          vaccineId: 'vac_polio',
          doseNumber: 2,
          recommendedAgeMonths: 2,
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

  Widget createSubject({
    required Widget child,
    required FakeVisitsRepository fakeVisitsRepo,
    FakeChildrenRepository? fakeChildrenRepo,
    FakeFacilityRepository? fakeFacilityRepo,
    FakeImmunizationStatusRepository? fakeImmRepo,
    FakeCatalogsRepository? fakeCatalogsRepo,
    CurrentUser? currentUser,
  }) {
    final effectiveUser =
        currentUser ??
        const CurrentUser(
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

    return ForuiTestWrapper(
      overrides: [
        sessionProvider.overrideWith(
          () => TestSessionNotifier(SessionAuthenticated(effectiveUser)),
        ),
        visitsRepositoryProvider.overrideWithValue(fakeVisitsRepo),
        childrenRepositoryProvider.overrideWithValue(
          fakeChildrenRepo ??
              FakeChildrenRepository(
                childDetail: testChild,
                barcodeSvg: '<svg/>',
                qrCodeSvg: '<svg/>',
              ),
        ),
        facilityRepositoryProvider.overrideWithValue(
          fakeFacilityRepo ??
              FakeFacilityRepository(myFacilities: testFacilities),
        ),
        immunizationStatusRepositoryProvider.overrideWithValue(
          fakeImmRepo ?? FakeImmunizationStatusRepository(status: testStatus),
        ),
        catalogsRepositoryProvider.overrideWithValue(
          fakeCatalogsRepo ?? FakeCatalogsRepository(catalogs: testCatalogs),
        ),
      ],
      child: child,
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1.0;
  }

  group('NewVisitScreen (Intake)', () {
    testWidgets('pre-selects smart default facility matching child wilayah', (
      tester,
    ) async {
      configureViewport(tester);
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeVisitsRepo = FakeVisitsRepository();

      await tester.pumpWidget(
        createSubject(
          child: const NewVisitScreen(childId: 'ch_test_1'),
          fakeVisitsRepo: fakeVisitsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Expect Posyandu Kabobona selected
      expect(find.textContaining('Posyandu Kabobona'), findsOneWidget);
      expect(find.byKey(const Key('zero_facility_guard_banner')), findsNothing);
    });

    testWidgets(
      'displays 0-facility guard banner and disables submit when no facilities assigned',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();
        final fakeFacilityRepo = FakeFacilityRepository(myFacilities: const []);

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
            fakeFacilityRepo: fakeFacilityRepo,
            currentUser: const CurrentUser(
              id: 'usr_staff_1',
              name: 'Staff No Facility',
              email: 'staff@example.com',
              role: UserRole.staff,
              status: UserStatus.active,
              facilities: [],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('zero_facility_guard_banner')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'No assigned facilities. Please contact an administrator',
          ),
          findsOneWidget,
        );

        // Buttons should be disabled
        final commitBtn = tester.widget<FButton>(
          find.byKey(const Key('save_and_commit_button')),
        );
        expect(commitBtn.onPress, isNull);
      },
    );

    testWidgets(
      'Admin opening New Visit queries facilities using FacilityListQuery(pageSize: 1000)',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();
        final fakeFacilityRepo = FakeFacilityRepository(
          facilitiesList: PaginatedList<Facility>(
            items: testFacilities,
            total: testFacilities.length,
            page: 1,
            pageSize: 1000,
            totalPages: 1,
          ),
          myFacilities: const [],
        );

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
            fakeFacilityRepo: fakeFacilityRepo,
            currentUser: const CurrentUser(
              id: 'usr_admin_1',
              name: 'Admin User',
              email: 'admin@example.com',
              role: UserRole.admin,
              status: UserStatus.active,
              facilities: [],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(fakeFacilityRepo.recordedCalls, isNotEmpty);
        final adminCall = fakeFacilityRepo.recordedCalls.first;
        expect(adminCall.pageSize, 1000);
      },
    );

    testWidgets(
      'displays recommended dose chips and tapping chip adds dose row',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Check recommended dose chips rendered
        expect(
          find.byKey(const Key('recommended_chip_vac_bcg_1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('recommended_chip_vac_polio_1')),
          findsOneWidget,
        );

        // Initially no doses selected (lot field is hidden, footer shows 0 doses)
        expect(find.text('Lot / Batch # (Optional)'), findsNothing);
        expect(find.text('0 doses · Growth off · 0 KIPI'), findsOneWidget);

        // Tap BCG #1 chip
        await tester.tap(find.byKey(const Key('recommended_chip_vac_bcg_1')));
        await tester.pumpAndSettle();

        // BCG #1 should now be selected with its always-expanded lot input
        expect(find.text('Lot / Batch # (Optional)'), findsOneWidget);
        expect(find.text('1 dose · Growth off · 0 KIPI'), findsOneWidget);

        // Tap chip again to toggle/remove it
        await tester.tap(find.byKey(const Key('recommended_chip_vac_bcg_1')));
        await tester.pumpAndSettle();

        expect(find.text('Lot / Batch # (Optional)'), findsNothing);
        expect(find.text('0 doses · Growth off · 0 KIPI'), findsOneWidget);
      },
    );

    testWidgets(
      'changing visit date queries recommended doses with UTC midnight timestamp and reloads chips',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();
        final fakeImmRepo = FakeImmunizationStatusRepository(
          status: testStatus,
        );

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
            fakeImmRepo: fakeImmRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('recommended_chip_vac_bcg_1')),
          findsOneWidget,
        );
        final initialCallCount = fakeImmRepo.getStatusCallCount;

        // Simulate picking a new date
        final vitalsSection = tester.widget<VisitDateAndVitalsSection>(
          find.byType(VisitDateAndVitalsSection),
        );
        final pickedDate = DateTime(2026, 8, 20, 15, 30);
        vitalsSection.onDateSelected(pickedDate);
        await tester.pumpAndSettle();

        expect(fakeImmRepo.getStatusCallCount, greaterThan(initialCallCount));
        expect(fakeImmRepo.lastAsOf, equals(DateTime.utc(2026, 8, 20)));
      },
    );

    testWidgets(
      'prevents duplicate vaccine + dose number combination with validation error',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Add 2 custom dose rows via the inline composer
        await tester.tap(find.byKey(const Key('add_dose_row_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_custom_dose_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_dose_row_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_custom_dose_button')));
        await tester.pumpAndSettle();

        // Both rows default to first vaccine (BCG) and Dose 1 -> Duplicate!
        expect(
          find.byKey(const Key('duplicate_dose_error_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('Duplicate dose detected!'), findsOneWidget);
      },
    );

    testWidgets('validates clinical bounds for growth measurement', (
      tester,
    ) async {
      configureViewport(tester);
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeVisitsRepo = FakeVisitsRepository();

      await tester.pumpWidget(
        createSubject(
          child: const NewVisitScreen(childId: 'ch_test_1'),
          fakeVisitsRepo: fakeVisitsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enable growth measurement
      await tester.tap(find.byKey(const Key('growth_measurement_switch')));
      await tester.pumpAndSettle();

      // Enter out-of-bounds weight (e.g. 0.1 kg) and height (e.g. 10 cm)
      await tester.enterText(
        find.byKey(const Key('growth_weight_field')),
        '0.1',
      );
      await tester.enterText(
        find.byKey(const Key('growth_height_field')),
        '10',
      );
      await tester.enterText(
        find.byKey(const Key('growth_head_circumference_field')),
        '5',
      );

      // Tap save draft to trigger validation
      await tester.tap(find.byKey(const Key('save_draft_button')));
      await tester.pumpAndSettle();

      expect(find.text('0.5 - 200 kg'), findsOneWidget);
      expect(find.text('30 - 250 cm'), findsOneWidget);
      expect(find.text('20 - 100 cm'), findsOneWidget);
    });

    testWidgets(
      'shows informative notice when child has no prior immunizations for KIPI',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository(initialVisits: const []);

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Enable KIPI
        await tester.tap(find.byKey(const Key('kipi_reporting_switch')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('kipi_no_prior_doses_notice')),
          findsOneWidget,
        );
        expect(
          find.text(
            'No prior immunization records found for this child to link a KIPI report.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'populates prior dose choices in KIPI report when prior doses exist',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final priorVisit = Visit(
          id: 'vis_prior_1',
          childId: 'ch_test_1',
          facilityId: 'fac_kabobona',
          recordedById: 'usr_1',
          status: VisitStatus.committed,
          active: true,
          visitDate: DateTime(2024, 1, 10),
          recordedAt: DateTime(2024, 1, 10),
          createdAt: DateTime(2024, 1, 10),
          updatedAt: DateTime(2024, 1, 10),
          facility: const VisitFacility(
            id: 'fac_kabobona',
            name: 'Posyandu Kabobona',
          ),
          recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
          immunizations: [
            ImmunizationRecord(
              id: 'ir_prior_1',
              visitId: 'vis_prior_1',
              vaccineId: 'vac_bcg',
              doseNumber: 1,
              vaccineNameSnapshot: 'BCG',
              createdAt: DateTime(2024, 1, 10),
              updatedAt: DateTime(2024, 1, 10),
              vaccine: const ImmunizationVaccine(id: 'vac_bcg', name: 'BCG'),
            ),
          ],
        );
        final fakeVisitsRepo = FakeVisitsRepository(
          initialVisits: [priorVisit],
        );

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Enable KIPI
        await tester.tap(find.byKey(const Key('kipi_reporting_switch')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('add_kipi_row_button')), findsOneWidget);
        await tester.tap(find.byKey(const Key('add_kipi_row_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('kipi_report_row_0')), findsOneWidget);
        expect(
          find.byKey(const Key('kipi_prior_dose_dropdown_0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('kipi_reaction_type_dropdown_0')),
          findsOneWidget,
        );
      },
    );

    testWidgets('submits uncommitted draft visit and closes screen', (
      tester,
    ) async {
      configureViewport(tester);
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeVisitsRepo = FakeVisitsRepository();

      await tester.pumpWidget(
        createSubject(
          child: const NewVisitScreen(childId: 'ch_test_1'),
          fakeVisitsRepo: fakeVisitsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Enter temperature
      await tester.enterText(
        find.byKey(const Key('temperature_field')),
        '36.7',
      );

      // Tap Save as Draft
      await tester.tap(find.byKey(const Key('save_draft_button')));
      await tester.pumpAndSettle();

      expect(fakeVisitsRepo.capturedCreateRequests.length, 1);
      final req = fakeVisitsRepo.capturedCreateRequests.first;
      expect(req.commit, isFalse);
      expect(req.childId, 'ch_test_1');
      expect(req.facilityId, 'fac_kabobona');
      expect(req.temperature, 36.7);
    });

    testWidgets('commit visit shows confirmation dialog before committing', (
      tester,
    ) async {
      configureViewport(tester);
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeVisitsRepo = FakeVisitsRepository();

      await tester.pumpWidget(
        createSubject(
          child: const NewVisitScreen(childId: 'ch_test_1'),
          fakeVisitsRepo: fakeVisitsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Tap Save & Commit
      await tester.tap(find.byKey(const Key('save_and_commit_button')));
      await tester.pumpAndSettle();

      // Dialog should be visible
      expect(find.text('Commit Clinical Visit?'), findsOneWidget);
      expect(
        find.byKey(const Key('confirm_commit_dialog_button')),
        findsOneWidget,
      );

      // Confirm
      await tester.tap(find.byKey(const Key('confirm_commit_dialog_button')));
      await tester.pumpAndSettle();

      expect(fakeVisitsRepo.capturedCreateRequests.length, 1);
      final req = fakeVisitsRepo.capturedCreateRequests.first;
      expect(req.commit, isTrue);
    });

    testWidgets(
      'retry on failed Save as Draft resubmits with commit: false and stable idempotency key without dialog',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();
        fakeVisitsRepo.nextCreateError = const AppException(
          'Network timeout on draft',
          code: AppErrorCode.networkError,
        );

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Attempt Save as Draft (commit: false)
        await tester.tap(find.byKey(const Key('save_draft_button')));
        await tester.pumpAndSettle();

        // Error banner appears
        expect(
          find.byKey(const Key('submission_error_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('Network timeout on draft'), findsOneWidget);
        expect(fakeVisitsRepo.capturedCreateRequests.length, 1);
        expect(fakeVisitsRepo.capturedCreateRequests.first.commit, isFalse);
        final firstKey = fakeVisitsRepo.capturedIdempotencyKeys.first;

        // Clear error and tap Retry
        fakeVisitsRepo.nextCreateError = null;
        await tester.tap(find.byKey(const Key('retry_submission_button')));
        await tester.pumpAndSettle();

        // Dialog should NOT be shown; request should be resubmitted with commit: false and same idempotency key
        expect(find.text('Commit Clinical Visit?'), findsNothing);
        expect(fakeVisitsRepo.capturedCreateRequests.length, 2);
        expect(fakeVisitsRepo.capturedCreateRequests[1].commit, isFalse);
        expect(fakeVisitsRepo.capturedIdempotencyKeys[1], equals(firstKey));
      },
    );

    testWidgets(
      'retry on failed Save & Commit resubmits with commit: true and stable idempotency key without re-prompting',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeVisitsRepo = FakeVisitsRepository();
        fakeVisitsRepo.nextCreateError = const AppException(
          'Network timeout',
          code: AppErrorCode.networkError,
        );

        await tester.pumpWidget(
          createSubject(
            child: const NewVisitScreen(childId: 'ch_test_1'),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Attempt commit
        await tester.tap(find.byKey(const Key('save_and_commit_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_commit_dialog_button')));
        await tester.pumpAndSettle();

        // Error banner should appear
        expect(
          find.byKey(const Key('submission_error_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('Network timeout'), findsOneWidget);
        expect(fakeVisitsRepo.capturedIdempotencyKeys.length, 1);
        final firstKey = fakeVisitsRepo.capturedIdempotencyKeys.first;
        expect(fakeVisitsRepo.capturedCreateRequests.first.commit, isTrue);

        // Reset error and retry
        fakeVisitsRepo.nextCreateError = null;
        await tester.tap(find.byKey(const Key('retry_submission_button')));
        await tester.pumpAndSettle();

        // Resubmits directly without re-prompting commit dialog
        expect(find.text('Commit Clinical Visit?'), findsNothing);
        expect(fakeVisitsRepo.capturedCreateRequests.length, 2);
        expect(fakeVisitsRepo.capturedCreateRequests[1].commit, isTrue);
        expect(fakeVisitsRepo.capturedIdempotencyKeys.length, 2);
        final retryKey = fakeVisitsRepo.capturedIdempotencyKeys[1];
        expect(retryKey, equals(firstKey));
      },
    );
  });

  group('EditVisitDraftScreen', () {
    testWidgets(
      'locks committed visits with permanent error banner and CTA to return',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final committedVisit = Visit(
          id: 'vis_committed_1',
          childId: 'ch_test_1',
          facilityId: 'fac_kabobona',
          recordedById: 'usr_1',
          status: VisitStatus.committed,
          active: true,
          visitDate: DateTime(2024, 1, 10),
          recordedAt: DateTime(2024, 1, 10),
          createdAt: DateTime(2024, 1, 10),
          updatedAt: DateTime(2024, 1, 10),
          facility: const VisitFacility(
            id: 'fac_kabobona',
            name: 'Posyandu Kabobona',
          ),
          recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
        );
        final fakeVisitsRepo = FakeVisitsRepository(
          initialVisits: [committedVisit],
        );

        await tester.pumpWidget(
          createSubject(
            child: const EditVisitDraftScreen(
              childId: 'ch_test_1',
              visitId: 'vis_committed_1',
            ),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('committed_visit_lock_screen')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Committed visits are permanently locked and cannot be edited.',
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('return_to_child_detail_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'pre-fills draft fields, allows updating and saving draft changes',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftVisit = Visit(
          id: 'vis_draft_1',
          childId: 'ch_test_1',
          facilityId: 'fac_kabobona',
          recordedById: 'usr_1',
          status: VisitStatus.uncommitted,
          active: true,
          visitDate: DateTime(2024, 5, 20),
          recordedAt: DateTime(2024, 5, 20),
          createdAt: DateTime(2024, 5, 20),
          updatedAt: DateTime(2024, 5, 20),
          temperature: 36.5,
          facility: const VisitFacility(
            id: 'fac_kabobona',
            name: 'Posyandu Kabobona',
          ),
          recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
          growthMeasurement: GrowthMeasurement(
            id: 'gm_1',
            visitId: 'vis_draft_1',
            weightKg: 7.2,
            heightCm: 65.0,
            headCircumferenceCm: 42.0,
            createdAt: DateTime(2024, 5, 20),
            updatedAt: DateTime(2024, 5, 20),
          ),
        );
        final fakeVisitsRepo = FakeVisitsRepository(
          initialVisits: [draftVisit],
        );

        await tester.pumpWidget(
          createSubject(
            child: const EditVisitDraftScreen(
              childId: 'ch_test_1',
              visitId: 'vis_draft_1',
            ),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Verify pre-filled temperature and growth
        expect(find.text('36.5'), findsOneWidget);
        expect(find.text('7.2'), findsOneWidget);
        expect(find.text('65.0'), findsOneWidget);

        // Edit temperature
        await tester.enterText(
          find.byKey(const Key('temperature_field')),
          '37.1',
        );

        // Tap Save Changes
        await tester.tap(find.byKey(const Key('save_changes_button')));
        await tester.pumpAndSettle();

        expect(fakeVisitsRepo.capturedUpdateCalls.length, 1);
        final updateCall = fakeVisitsRepo.capturedUpdateCalls.first;
        expect(updateCall['id'], 'vis_draft_1');
        final req = updateCall['request'];
        expect(req.temperature, 37.1);
      },
    );

    testWidgets(
      'changing draft visit date queries recommended doses with UTC midnight timestamp',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftVisit = Visit(
          id: 'vis_draft_2',
          childId: 'ch_test_1',
          facilityId: 'fac_kabobona',
          recordedById: 'usr_1',
          status: VisitStatus.uncommitted,
          active: true,
          visitDate: DateTime(2024, 5, 20),
          recordedAt: DateTime(2024, 5, 20),
          createdAt: DateTime(2024, 5, 20),
          updatedAt: DateTime(2024, 5, 20),
          facility: const VisitFacility(
            id: 'fac_kabobona',
            name: 'Posyandu Kabobona',
          ),
          recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
        );
        final fakeVisitsRepo = FakeVisitsRepository(
          initialVisits: [draftVisit],
        );
        final fakeImmRepo = FakeImmunizationStatusRepository(
          status: testStatus,
        );

        await tester.pumpWidget(
          createSubject(
            child: const EditVisitDraftScreen(
              childId: 'ch_test_1',
              visitId: 'vis_draft_2',
            ),
            fakeVisitsRepo: fakeVisitsRepo,
            fakeImmRepo: fakeImmRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Initial load uses pre-filled draft date at UTC midnight.
        expect(fakeImmRepo.lastAsOf, equals(DateTime.utc(2024, 5, 20)));
        final initialCallCount = fakeImmRepo.getStatusCallCount;

        // Simulate picking a new date with non-midnight local time.
        final vitalsSection = tester.widget<VisitDateAndVitalsSection>(
          find.byType(VisitDateAndVitalsSection),
        );
        vitalsSection.onDateSelected(DateTime(2024, 6, 3, 15, 30));
        await tester.pumpAndSettle();

        expect(fakeImmRepo.getStatusCallCount, greaterThan(initialCallCount));
        expect(fakeImmRepo.lastAsOf, equals(DateTime.utc(2024, 6, 3)));
      },
    );
    testWidgets(
      'preserves saved KIPI reports and synthesizes selectable dropdown label from embedded summary for legacy doses',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftVisit = Visit(
          id: 'vis_draft_kipi_1',
          childId: 'ch_test_1',
          facilityId: 'fac_kabobona',
          recordedById: 'usr_1',
          status: VisitStatus.uncommitted,
          active: true,
          visitDate: DateTime.parse('2024-05-20T00:00:00.000Z'),
          recordedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
          createdAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
          updatedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
          facility: const VisitFacility(
            id: 'fac_kabobona',
            name: 'Posyandu Kabobona',
          ),
          recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
          kipiReports: [
            KipiReport(
              id: 'kp_legacy_1',
              visitId: 'vis_draft_kipi_1',
              immunizationRecordId: 'ir_legacy_dose_1',
              reactionTypeId: 'rt_fever',
              reactionTypeNameSnapshot: 'Demam',
              createdAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
              updatedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
              reactionType: const KipiReactionType(
                id: 'rt_fever',
                name: 'Demam',
              ),
              immunizationRecord: const KipiImmunizationRecordSummary(
                id: 'ir_legacy_dose_1',
                vaccineNameSnapshot: 'BCG',
                doseNumber: 1,
              ),
              notes: 'Mild fever post vaccination',
            ),
          ],
        );

        final fakeVisitsRepo = FakeVisitsRepository(
          initialVisits: [draftVisit],
        );

        await tester.pumpWidget(
          createSubject(
            child: const EditVisitDraftScreen(
              childId: 'ch_test_1',
              visitId: 'vis_draft_kipi_1',
            ),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Switch should be enabled and dropdown should render synthesized label
        expect(find.byKey(const Key('kipi_reporting_switch')), findsOneWidget);
        expect(find.byKey(const Key('kipi_report_row_0')), findsOneWidget);
        expect(find.text('BCG #1 (2024-05-20)'), findsOneWidget);

        // Submit changes and verify KIPI report is preserved
        await tester.tap(find.byKey(const Key('save_changes_button')));
        await tester.pumpAndSettle();

        expect(fakeVisitsRepo.capturedUpdateCalls.length, 1);
        final req =
            fakeVisitsRepo.capturedUpdateCalls.first['request']
                as UpdateVisitRequest;
        expect(req.kipiReports, isNotNull);
        expect(req.kipiReports!.length, 1);
        expect(req.kipiReports!.first.immunizationRecordId, 'ir_legacy_dose_1');
        expect(req.kipiReports!.first.reactionTypeId, 'rt_fever');
      },
    );

    testWidgets(
      'prunes orphan KIPI reference when referenced draft dose is removed during edit',
      (tester) async {
        configureViewport(tester);
        addTearDown(() => tester.view.resetPhysicalSize());

        final draftVisit = Visit(
          id: 'vis_draft_kipi_orphan',
          childId: 'ch_test_1',
          facilityId: 'fac_kabobona',
          recordedById: 'usr_1',
          status: VisitStatus.uncommitted,
          active: true,
          visitDate: DateTime.parse('2024-05-20T00:00:00.000Z'),
          recordedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
          createdAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
          updatedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
          facility: const VisitFacility(
            id: 'fac_kabobona',
            name: 'Posyandu Kabobona',
          ),
          recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
          immunizations: [
            ImmunizationRecord(
              id: 'ir_draft_dose_to_remove',
              visitId: 'vis_draft_kipi_orphan',
              vaccineId: 'vac_bcg',
              doseNumber: 1,
              vaccineNameSnapshot: 'BCG',
              createdAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
              updatedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
              vaccine: const ImmunizationVaccine(id: 'vac_bcg', name: 'BCG'),
            ),
          ],
          kipiReports: [
            KipiReport(
              id: 'kp_orphan_1',
              visitId: 'vis_draft_kipi_orphan',
              immunizationRecordId: 'ir_draft_dose_to_remove',
              reactionTypeId: 'rt_fever',
              reactionTypeNameSnapshot: 'Demam',
              createdAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
              updatedAt: DateTime.parse('2024-05-20T00:00:00.000Z'),
              reactionType: const KipiReactionType(
                id: 'rt_fever',
                name: 'Demam',
              ),
              immunizationRecord: const KipiImmunizationRecordSummary(
                id: 'ir_draft_dose_to_remove',
                vaccineNameSnapshot: 'BCG',
                doseNumber: 1,
              ),
            ),
          ],
        );

        final fakeVisitsRepo = FakeVisitsRepository(
          initialVisits: [draftVisit],
        );

        await tester.pumpWidget(
          createSubject(
            child: const EditVisitDraftScreen(
              childId: 'ch_test_1',
              visitId: 'vis_draft_kipi_orphan',
            ),
            fakeVisitsRepo: fakeVisitsRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Remove the administered draft dose
        expect(find.byKey(const Key('remove_dose_button_0')), findsOneWidget);
        await tester.tap(find.byKey(const Key('remove_dose_button_0')));
        await tester.pumpAndSettle();

        // Submit changes
        await tester.tap(find.byKey(const Key('save_changes_button')));
        await tester.pumpAndSettle();

        expect(fakeVisitsRepo.capturedUpdateCalls.length, 1);
        final req =
            fakeVisitsRepo.capturedUpdateCalls.first['request']
                as UpdateVisitRequest;
        // Orphan KIPI referencing removed draft dose must be pruned to avoid 400
        expect(req.kipiReports, isEmpty);
      },
    );

    testWidgets(
      'renders without overflow across 400, 700, 1000, and 1400 logical px',
      (tester) async {
        addTearDown(() => tester.view.resetPhysicalSize());
        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;

          final fakeVisitsRepo = FakeVisitsRepository(
            initialVisits: [
              Visit(
                id: 'vis_draft_resp',
                childId: 'ch_test_1',
                facilityId: 'fac_kabobona',
                facility: const VisitFacility(
                  id: 'fac_kabobona',
                  name: 'Posyandu Kabobona',
                ),
                recordedById: 'usr_kader',
                recordedBy: const VisitUser(
                  id: 'usr_kader',
                  name: 'Kader Satu',
                ),
                visitDate: DateTime.utc(2026, 2, 1),
                recordedAt: DateTime.utc(2026, 2, 1),
                status: VisitStatus.uncommitted,
                active: true,
                createdAt: DateTime.utc(2026, 2, 1),
                updatedAt: DateTime.utc(2026, 2, 1),
              ),
            ],
          );
          await tester.pumpWidget(
            createSubject(
              child: const EditVisitDraftScreen(
                childId: 'ch_test_1',
                visitId: 'vis_draft_resp',
              ),
              fakeVisitsRepo: fakeVisitsRepo,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Edit Draft Visit'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('NewVisitScreen responsive', () {
    testWidgets(
      'renders without overflow across 400, 700, 1000, and 1400 logical px',
      (tester) async {
        addTearDown(() => tester.view.resetPhysicalSize());
        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            createSubject(
              child: const NewVisitScreen(childId: 'ch_test_1'),
              fakeVisitsRepo: FakeVisitsRepository(),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Record Clinical Visit'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
