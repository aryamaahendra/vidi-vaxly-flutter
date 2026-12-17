import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/app.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/children/data/models/child_detail.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/children/data/models/child_list_item.dart';
import 'package:my_app/features/children/data/models/child_registration_result.dart';
import 'package:my_app/features/children/data/models/clinical_triage.dart';
import 'package:my_app/features/children/data/models/paginated_children.dart';
import 'package:my_app/features/children/presentation/providers/children_providers.dart';
import 'package:my_app/features/children/presentation/views/child_detail_screen.dart';
import 'package:my_app/features/children/presentation/views/register_child_screen.dart';
import 'package:my_app/features/children/presentation/widgets/kms_card.dart';
import 'package:my_app/features/home/presentation/widgets/dashboard_quick_actions.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/reference_providers.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';
import 'package:my_app/shared/repositories/visits_repository.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_catalogs_repository.dart';
import '../helpers/fake_children_repository.dart';
import '../helpers/fake_facility_repository.dart';
import '../helpers/fake_immunization_status_repository.dart';
import '../helpers/fake_overdue_repository.dart';
import '../helpers/fake_token_storage.dart';
import '../helpers/fake_visits_repository.dart';
import '../helpers/fake_locale_storage.dart';
import '../helpers/fake_wilayah_repository.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const staffUser = CurrentUser(
    id: 'usr_staff_melati',
    name: 'Kader Melati',
    email: 'kader.melati@vidi-vaxly.local',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_kabobona',
        name: 'Posyandu Kabobona',
        type: FacilityType.posyandu,
        code: 'PSY-KB-01',
        wilayahId: 'wil_kabobona',
      ),
    ],
  );

  final childDetailFixture = ChildDetail(
    id: 'ch_e2e_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    placeOfBirth: 'Bogor',
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      ChildGuardian(
        id: 'cg_e2e_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
        address: 'Desa Kabobona RT 01 / RW 02',
      ),
    ],
    createdAt: DateTime(2023, 6, 15),
    updatedAt: DateTime(2023, 6, 15),
  );

  final clinicalTriageFixture = ClinicalTriage(
    id: 'ch_e2e_1',
    name: 'Muhammad Rizky',
    medicalRecordId: 'IMN-2024-00042',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    active: true,
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      TriageGuardian(
        id: 'cg_e2e_1',
        name: 'Siti Rahma',
        relationship: 'Mother',
        phone: '+6281234567890',
      ),
    ],
    immunizationStatus: TriageImmunizationStatus(
      childId: 'ch_e2e_1',
      childOverallStatus: ChildOverallStatus.overdue,
      dosesCompleted: 1,
      seriesCompletion: const SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 1,
      ),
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
    ),
  );

  final testVaccines = [
    const Vaccine(
      id: 'vac_polio',
      name: 'Polio (bOPV)',
      description: 'Oral Polio Vaccine',
      doses: [
        VaccineDoseSchedule(
          id: 'vd_polio_1',
          vaccineId: 'vac_polio',
          doseNumber: 1,
          recommendedAgeMonths: 1,
        ),
        VaccineDoseSchedule(
          id: 'vd_polio_2',
          vaccineId: 'vac_polio',
          doseNumber: 2,
          recommendedAgeMonths: 2,
        ),
      ],
    ),
  ];

  final testCatalogs = Catalogs(
    vaccines: testVaccines,
    reactionTypes: const [
      ReactionType(id: 'rx_fever', name: 'Demam Ringan', active: true),
    ],
  );

  final testStatus = ImmunizationStatus(
    childId: 'ch_e2e_1',
    childOverallStatus: ChildOverallStatus.overdue,
    seriesCompletion: const SeriesCompletion(
      isComplete: false,
      totalSeries: 5,
      completedSeries: 1,
    ),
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
    nextDueDoses: [],
    vaccines: [],
  );

  testWidgets('End-to-End Clinical Journey: Sign In -> Dashboard -> Scanner Triage -> '
      'Register Child -> KMS Card & Child Detail -> Save Draft Visit -> '
      'Edit & Commit Visit -> Overdue Outreach -> Profile Sign Out', (tester) async {
    // Set desktop / large viewport for predictable UI
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    // Prepare in-memory fake repositories
    final tokenStorage = FakeTokenStorage();
    final authRepo = FakeAuthRepository(
      tokenStorage: tokenStorage,
      currentUser: staffUser,
    );
    final childrenRepo = FakeChildrenRepository(
      childDetail: childDetailFixture,
      triageResult: clinicalTriageFixture,
      childrenList: PaginatedChildren(
        items: [
          ChildListItem(
            id: childDetailFixture.id,
            name: childDetailFixture.name,
            medicalRecordId: childDetailFixture.medicalRecordId,
            dateOfBirth: childDetailFixture.dateOfBirth,
            sex: childDetailFixture.sex,
            wilayah: childDetailFixture.wilayah,
          ),
        ],
        total: 1,
        page: 1,
        pageSize: 15,
        totalPages: 1,
      ),
      createResult: ChildRegistrationSuccess(childDetailFixture),
    );
    final visitsRepo = FakeVisitsRepository();
    final overdueRepo = FakeOverdueRepository(
      overdueResponse: OverdueListResponse(
        items: [
          OverdueChild(
            id: childDetailFixture.id,
            name: childDetailFixture.name,
            medicalRecordId: childDetailFixture.medicalRecordId,
            facilityId: 'fac_kabobona',
            facilityName: 'Posyandu Kabobona',
            wilayahId: 'wil_kabobona',
            wilayahName: 'Kabobona',
            dateOfBirth: childDetailFixture.dateOfBirth,
            sex: childDetailFixture.sex,
            daysOverdue: 25,
            overdueDoses: [
              OverdueChildDose(
                vaccineName: 'Polio (bOPV)',
                doseNumber: 2,
                dueDate: DateTime(2023, 8, 15),
                recommendedAgeMonths: 2,
                daysOverdue: 25,
              ),
            ],
          ),
        ],
        total: 1,
        page: 1,
        pageSize: 15,
        totalPages: 1,
        hasNextPage: false,
        hasPreviousPage: false,
      ),
    );
    final facilityRepo = FakeFacilityRepository(
      myFacilities: [
        const Facility(
          id: 'fac_kabobona',
          name: 'Posyandu Kabobona',
          type: FacilityType.posyandu,
          code: 'PSY-KB-01',
          wilayahId: 'wil_kabobona',
          active: true,
        ),
      ],
    );
    final catalogsRepo = FakeCatalogsRepository(catalogs: testCatalogs);
    final immStatusRepo = FakeImmunizationStatusRepository(status: testStatus);
    final wilayahRepo = FakeWilayahRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fakeLocaleStorageOverride,
          databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          authRepositoryProvider.overrideWithValue(authRepo),
          childrenRepositoryProvider.overrideWithValue(childrenRepo),
          visitsRepositoryProvider.overrideWithValue(visitsRepo),
          overdueRepositoryProvider.overrideWithValue(overdueRepo),
          facilityRepositoryProvider.overrideWithValue(facilityRepo),
          catalogsRepositoryProvider.overrideWithValue(catalogsRepo),
          immunizationStatusRepositoryProvider.overrideWithValue(immStatusRepo),
          wilayahRepositoryProvider.overrideWithValue(wilayahRepo),
        ],
        child: const MyApp(),
      ),
    );
    await tester.pumpAndSettle();

    // =========================================================================
    // Step 1: Sign In
    // =========================================================================
    expect(find.text('Sign In'), findsOneWidget);
    final emailField = find.byType(EditableText).first;
    final passwordField = find.byType(EditableText).at(1);

    await tester.enterText(emailField, 'kader.melati@vidi-vaxly.local');
    await tester.enterText(passwordField, 'password123');
    await tester.pump();

    final signInButton = find.widgetWithText(FButton, 'Sign In');
    expect(signInButton, findsOneWidget);
    await tester.tap(signInButton);
    await tester.pumpAndSettle();

    // =========================================================================
    // Step 2: Dashboard
    // =========================================================================
    expect(
      find.byKey(const Key('home_user_header_profile_tap')),
      findsOneWidget,
    );
    expect(find.byType(DashboardQuickActions), findsOneWidget);

    // =========================================================================
    // Step 3: Scanner Triage
    // =========================================================================
    await tester.tap(find.text('Scanner'));
    await tester.pumpAndSettle();

    expect(find.text('Barcode / QR Lookup'), findsOneWidget);

    // Look up child by MRID in manual input
    final manualInput = find.byKey(const Key('scanner_manual_input_field'));
    expect(manualInput, findsOneWidget);
    await tester.enterText(manualInput, 'IMN-2024-00042');
    await tester.pump();

    final submitLookup = find.byKey(const Key('scanner_manual_submit_button'));
    expect(submitLookup, findsOneWidget);
    await tester.tap(submitLookup);
    await tester.pumpAndSettle();

    // Triage result displayed
    expect(find.text('Muhammad Rizky'), findsWidgets);
    expect(find.text('IMN-2024-00042'), findsWidgets);
    expect(find.byKey(const Key('triage_record_visit_button')), findsOneWidget);
    expect(find.byKey(const Key('triage_open_record_button')), findsOneWidget);

    // =========================================================================
    // Step 4: Register Child
    // =========================================================================
    // Navigate to Children tab
    await tester.tap(find.text('Children'));
    await tester.pumpAndSettle();

    // Tap Register Child button (FloatingActionButton or action button)
    final addBtn = find.byKey(const Key('register_child_button'));
    expect(addBtn, findsOneWidget);
    await tester.tap(addBtn);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterChildScreen), findsOneWidget);
    // Fill registration form
    await tester.enterText(
      find.byKey(const Key('child_full_name_field')),
      'Muhammad Rizky',
    );
    await tester.enterText(
      find.byKey(const Key('guardian_full_name_field')),
      'Siti Rahma',
    );
    await tester.enterText(
      find.byKey(const Key('guardian_nik_field')),
      '3201015505900001',
    );
    await tester.enterText(
      find.byKey(const Key('guardian_phone_field')),
      '+6281234567890',
    );

    // Pick Date of Birth (ignore upstream forui 0.28.0 GridCalendar Header Ahem-font overflow)
    final originalOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('RenderFlex overflowed by')) {
        return;
      }
      originalOnError?.call(details);
    };
    try {
      await tester.ensureVisible(find.byKey(const Key('child_dob_picker')));
      await tester.tap(find.byKey(const Key('child_dob_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15').last);
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = originalOnError;
    }

    // Prefill wilayah cascade
    final registerElement = tester.element(find.byType(RegisterChildScreen));
    final regContainer = ProviderScope.containerOf(registerElement);
    await regContainer
        .read(wilayahCascadeFamily('child_domicile').notifier)
        .prefillFromWilayah(FakeWilayahRepository.defaultDesa);
    await tester.pumpAndSettle();

    // Submit registration
    await tester.ensureVisible(
      find.byKey(const Key('register_child_submit_button')),
    );
    await tester.tap(find.byKey(const Key('register_child_submit_button')));
    await tester.pumpAndSettle();

    expect(childrenRepo.createChildCallCount, 1);

    // =========================================================================
    // Step 5: KMS Card & Child Detail
    // =========================================================================
    // Registration replaces route with /children/${child.id}
    expect(find.byType(ChildDetailScreen), findsOneWidget);
    expect(find.text('IMN-2024-00042'), findsWidgets);
    expect(find.byType(KmsCard), findsOneWidget);

    // Tap fullscreen KMS card button
    final fullscreenKmsBtn = find.byKey(const Key('kms_fullscreen_button'));
    expect(fullscreenKmsBtn, findsOneWidget);
    await tester.tap(fullscreenKmsBtn);
    await tester.pumpAndSettle();

    // Verify Fullscreen KMS view
    expect(find.byKey(const Key('fullscreen_kms_back_button')), findsOneWidget);
    expect(find.byKey(const Key('fullscreen_barcode_svg')), findsOneWidget);
    expect(find.byKey(const Key('fullscreen_qr_svg')), findsOneWidget);

    // Tap back to Child Detail
    await tester.tap(find.byKey(const Key('fullscreen_kms_back_button')));
    await tester.pumpAndSettle();

    // =========================================================================
    // Step 6: Save Draft Visit
    // =========================================================================
    final recordVisitBtn = find.byKey(
      const Key('child_detail_record_visit_button'),
    );
    expect(recordVisitBtn, findsOneWidget);
    await tester.tap(recordVisitBtn);
    await tester.pumpAndSettle();

    expect(find.text('Record Clinical Visit'), findsOneWidget);

    // Enter temperature
    await tester.enterText(find.byKey(const Key('temperature_field')), '36.6');

    // Tap Save as Draft
    await tester.ensureVisible(find.byKey(const Key('save_draft_button')));
    await tester.tap(find.byKey(const Key('save_draft_button')));
    await tester.pumpAndSettle();

    expect(visitsRepo.capturedCreateRequests.length, 1);
    final createReq = visitsRepo.capturedCreateRequests.first;
    expect(createReq.commit, isFalse);
    expect(createReq.temperature, 36.6);

    // =========================================================================
    // Step 7: Edit & Commit Visit
    // =========================================================================
    // Check that the uncommitted draft is visible in visit timeline
    expect(find.text('DRAFT'), findsOneWidget);

    // The draft visit created in visitsRepo has id 'vis_fake_1'
    final editDraftBtn = find.byKey(const Key('edit_draft_button_vis_fake_1'));
    expect(editDraftBtn, findsOneWidget);
    await tester.tap(editDraftBtn);
    await tester.pumpAndSettle();

    expect(find.text('Edit Draft Visit'), findsOneWidget);
    expect(find.text('36.6'), findsOneWidget);

    // Update temperature
    await tester.enterText(find.byKey(const Key('temperature_field')), '37.0');

    // Save & Commit Visit from Edit Draft Screen
    await tester.ensureVisible(
      find.byKey(const Key('save_and_commit_draft_button')),
    );
    await tester.tap(find.byKey(const Key('save_and_commit_draft_button')));
    await tester.pumpAndSettle();

    // Dialog confirmation
    expect(find.text('Commit Clinical Visit?'), findsOneWidget);
    await tester.tap(
      find.byKey(const Key('confirm_commit_draft_dialog_button')),
    );
    await tester.pumpAndSettle();

    expect(visitsRepo.capturedCommitIds, contains('vis_fake_1'));
    // =========================================================================
    // Step 8: Overdue Outreach
    // =========================================================================
    await tester.tap(
      find.descendant(
        of: find.byType(FSidebar),
        matching: find.text('Overdue'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Muhammad Rizky'), findsWidgets);
    expect(find.text('25d overdue'), findsWidgets);

    // =========================================================================
    // Step 9: Profile Sign Out
    // =========================================================================
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    expect(find.text('Kader Melati'), findsOneWidget);
    expect(find.text('kader.melati@vidi-vaxly.local'), findsOneWidget);

    final signOutBtn = find.widgetWithText(FButton, 'Sign Out');
    expect(signOutBtn, findsOneWidget);
    await tester.tap(signOutBtn);
    await tester.pumpAndSettle();

    // Verified: back at Sign In screen with token cleared
    expect(find.text('Sign In'), findsOneWidget);
    expect(await tokenStorage.hasToken(), isFalse);
  });
}
