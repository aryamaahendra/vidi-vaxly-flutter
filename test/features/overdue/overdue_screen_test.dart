import 'dart:async';

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/features/overdue/presentation/views/overdue_screen.dart';
import 'package:aldol/shared/models/catalogs.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/facility.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/catalogs_repository.dart';
import 'package:aldol/shared/repositories/facility_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';
import 'package:aldol/shared/repositories/wilayah_repository.dart';

import '../../helpers/fake_catalogs_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_overdue_repository.dart';
import '../../helpers/fake_wilayah_repository.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testUserStaff = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Siti',
    email: 'bidan@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Posyandu Mawar',
        type: FacilityType.posyandu,
        wilayahId: 'wil_kabobona',
        active: true,
      ),
    ],
  );

  const testFacility1 = Facility(
    id: 'fac_1',
    name: 'Posyandu Mawar',
    type: FacilityType.posyandu,
    address: 'Jl. Mawar',
    active: true,
  );

  const testFacility2 = Facility(
    id: 'fac_2',
    name: 'Puskesmas Dolo',
    type: FacilityType.puskesmas,
    address: 'Jl. Trans Palu',
    active: true,
  );

  const testVaccinePolio = Vaccine(
    id: 'vac_polio',
    name: 'Polio (bOPV)',
    active: true,
  );

  const testVaccineDtp = Vaccine(
    id: 'vac_dtp',
    name: 'DPT-HB-Hib',
    active: true,
  );

  final sampleChild1 = OverdueChild(
    id: 'child_1',
    name: 'Muhammad Rizky',
    medicalRecordId: 'IMN-2024-00042',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_kabobona',
    wilayahName: 'Desa Kabobona',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    daysOverdue: 25,
    guardians: const [
      OverdueGuardian(
        id: 'g_1',
        name: 'Siti Rahma',
        phone: '+6281234567890',
        relationship: 'Mother',
      ),
    ],
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Polio (bOPV)',
        doseNumber: 2,
        dueDate: DateTime(2023, 8, 15),
        recommendedAgeMonths: 2,
        daysOverdue: 25,
      ),
    ],
  );

  final sampleChild2 = OverdueChild(
    id: 'child_2',
    name: 'Aisyah Putri',
    medicalRecordId: 'IMN-2024-00043',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_kabobona',
    wilayahName: 'Desa Kabobona',
    dateOfBirth: DateTime(2023, 4, 10),
    sex: ChildSex.female,
    daysOverdue: 75,
    guardians: const [
      OverdueGuardian(
        id: 'g_2',
        name: 'Ahmad Yani',
        phone: '+6289876543210',
        relationship: 'Father',
      ),
    ],
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'DPT-HB-Hib',
        doseNumber: 3,
        dueDate: DateTime(2023, 7, 10),
        recommendedAgeMonths: 4,
        daysOverdue: 75,
      ),
    ],
  );

  Widget createTestApp({
    required OverdueRepository overdueRepository,
    CatalogsRepository? catalogsRepository,
    FacilityRepository? facilityRepository,
    WilayahRepository? wilayahRepository,
    CurrentUser? currentUser,
    List<RouteBase>? extraRoutes,
  }) {
    final user = currentUser ?? testUserStaff;
    final catRepo =
        catalogsRepository ??
        FakeCatalogsRepository(
          catalogs: const Catalogs(
            vaccines: [testVaccinePolio, testVaccineDtp],
          ),
        );
    final facRepo =
        facilityRepository ??
        FakeFacilityRepository(myFacilities: [testFacility1, testFacility2]);
    final wilRepo = wilayahRepository ?? FakeWilayahRepository();

    final router = GoRouter(
      initialLocation: '/overdue',
      routes: [
        GoRoute(
          path: '/overdue',
          builder: (context, state) => const OverdueScreen(),
        ),
        ...?extraRoutes,
      ],
    );

    return ProviderScope(
      overrides: [
        sessionProvider.overrideWith(
          () => TestSessionNotifier(SessionAuthenticated(user)),
        ),
        overdueRepositoryProvider.overrideWithValue(overdueRepository),
        catalogsRepositoryProvider.overrideWithValue(catRepo),
        facilityRepositoryProvider.overrideWithValue(facRepo),
        wilayahRepositoryProvider.overrideWithValue(wilRepo),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: FLocalizations.localizationsDelegates,
        supportedLocales: FLocalizations.supportedLocales,
        theme: AppTheme.buildForui(ColorThemeId.sage)
            .toApproximateMaterialTheme(),
        builder: (context, child) => FTheme(
          data: AppTheme.buildForui(ColorThemeId.sage),
          child: FToaster(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }

  group('OverdueScreen Widget Tests', () {
    testWidgets(
      'renders compact layout with overdue cards and total count badge',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeOverdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleChild1, sampleChild2],
            total: 2,
            page: 1,
            pageSize: 15,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          createTestApp(overdueRepository: fakeOverdueRepo),
        );
        await tester.pumpAndSettle();

        // 0. Header row
        expect(find.text('Overdue Outreach'), findsOneWidget);
        expect(find.text('2 Overdue'), findsOneWidget);

        // 1. Overdue cards in compact list
        expect(find.byKey(const Key('overdue_compact_list')), findsOneWidget);
        expect(find.byKey(const Key('overdue_card_child_1')), findsOneWidget);
        expect(find.byKey(const Key('overdue_card_child_2')), findsOneWidget);

        // 3. Child details on compact preview card
        expect(find.text('Muhammad Rizky'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);
        expect(find.text('25d overdue'), findsOneWidget);
        expect(find.text('Polio (bOPV) · Dose 2'), findsOneWidget);
        expect(find.text('Siti Rahma'), findsOneWidget);

        // 4. Opening the card sheet reveals guardian contact and actions
        await tester.tap(find.byKey(const Key('overdue_card_child_1')));
        await tester.pumpAndSettle();
        expect(find.text('+6281234567890'), findsOneWidget);
        expect(find.byKey(const Key('record_visit_child_1')), findsOneWidget);
        expect(find.byKey(const Key('child_detail_child_1')), findsOneWidget);
      },
    );

    testWidgets('renders desktop/expanded layout with table rows (>= 840px)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      // Expanded table view
      expect(find.byKey(const Key('overdue_expanded_table')), findsOneWidget);
      expect(find.byKey(const Key('overdue_row_child_1')), findsOneWidget);
      expect(find.text('Child Name / MRID'), findsOneWidget);
      expect(find.text('Overdue Doses'), findsOneWidget);
    });

    testWidgets('tapping phone number copies to clipboard and shows SnackBar', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      // Open card detail sheet, then tap copy phone key
      await tester.tap(find.byKey(const Key('overdue_card_child_1')));
      await tester.pumpAndSettle();
      final copyButton = find.byKey(const Key('copy_phone_child_1'));
      expect(copyButton, findsOneWidget);
      await tester.tap(copyButton);
      await tester.pump(const Duration(milliseconds: 150));

      // Verify SnackBar
      expect(find.text('Copied +6281234567890'), findsOneWidget);
    });

    testWidgets('tapping overdue card navigates to /children/:id', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(500, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      String? navigatedChildId;
      await tester.pumpWidget(
        createTestApp(
          overdueRepository: fakeOverdueRepo,
          extraRoutes: [
            GoRoute(
              path: '/children/:id',
              builder: (context, state) {
                navigatedChildId = state.pathParameters['id'];
                return const Scaffold(body: Text('Child Detail Target'));
              },
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Muhammad Rizky'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('child_detail_child_1')));
      await tester.pumpAndSettle();

      expect(navigatedChildId, 'child_1');
      expect(find.text('Child Detail Target'), findsOneWidget);
    });

    testWidgets(
      'tapping Record Visit navigates to /children/:id/visits/new when user has facilities',
      (tester) async {
        tester.view.physicalSize = const Size(500, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeOverdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 15,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        String? navigatedChildId;
        await tester.pumpWidget(
          createTestApp(
            overdueRepository: fakeOverdueRepo,
            extraRoutes: [
              GoRoute(
                path: '/children/:id/visits/new',
                builder: (context, state) {
                  navigatedChildId = state.pathParameters['id'];
                  return const Scaffold(body: Text('New Visit Screen'));
                },
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('overdue_card_child_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('record_visit_child_1')));
        await tester.pumpAndSettle();

        expect(navigatedChildId, 'child_1');
        expect(find.text('New Visit Screen'), findsOneWidget);
      },
    );

    testWidgets(
      'guarded Record Visit shows warning snackbar if Staff user has 0 assigned facilities',
      (tester) async {
        tester.view.physicalSize = const Size(500, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeOverdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 15,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        final fakeFacilityRepo = FakeFacilityRepository(myFacilities: const []);

        await tester.pumpWidget(
          createTestApp(
            overdueRepository: fakeOverdueRepo,
            facilityRepository: fakeFacilityRepo,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('overdue_card_child_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('record_visit_child_1')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 150));

        expect(
          find.byKey(const Key('overdue_no_facilities_banner')),
          findsOneWidget,
        );
        expect(
          find.text(
            'Cannot record visit: staff account has 0 assigned facilities.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'search input triggers filtering on submit and clears on clear button',
      (tester) async {
        tester.view.physicalSize = const Size(800, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeOverdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 15,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          createTestApp(overdueRepository: fakeOverdueRepo),
        );
        await tester.pumpAndSettle();

        // ADR 0012: initial query has facilityId null (omitted)
        expect(fakeOverdueRepo.recordedQueries.first['facilityId'], isNull);

        // Enter search
        await tester.enterText(
          find.byKey(const Key('overdue_search_input')),
          'Rizky',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();

        expect(fakeOverdueRepo.recordedQueries.last['search'], 'Rizky');

        // Clear search
        await tester.tap(find.byKey(const Key('overdue_search_clear_button')));
        await tester.pumpAndSettle();

        expect(fakeOverdueRepo.recordedQueries.last['search'], isNull);
      },
    );

    testWidgets('overdueRange FilterChips update repository query parameters', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(900, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      // Tap Under 1 month
      await tester.tap(
        find.byKey(const Key('filter_chip_range_under_1_month')),
      );
      await tester.pumpAndSettle();

      expect(
        fakeOverdueRepo.recordedQueries.last['overdueRange'],
        OverdueRange.under1Month,
      );

      // Tap 1-3 months
      await tester.tap(
        find.byKey(const Key('filter_chip_range_1_to_3_months')),
      );
      await tester.pumpAndSettle();

      expect(
        fakeOverdueRepo.recordedQueries.last['overdueRange'],
        OverdueRange.oneToThreeMonths,
      );

      // Tap Over 3 months
      await tester.tap(
        find.byKey(const Key('filter_chip_range_over_3_months')),
      );
      await tester.pumpAndSettle();

      expect(
        fakeOverdueRepo.recordedQueries.last['overdueRange'],
        OverdueRange.overThreeMonths,
      );
    });

    testWidgets('sex dropdown updates query parameters', (tester) async {
      tester.view.physicalSize = const Size(900, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('overdue_filter_toggle_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('overdue_filter_sex_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Female').last);
      await tester.pumpAndSettle();

      expect(fakeOverdueRepo.recordedQueries.last['sex'], ChildSex.female);
    });

    testWidgets('vaccine and facility dropdowns update query parameters', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('overdue_filter_toggle_button')));
      await tester.pumpAndSettle();

      // Select Vaccine
      await tester.tap(
        find.byKey(const Key('overdue_filter_vaccine_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Polio (bOPV)').last);
      await tester.pumpAndSettle();

      expect(
        fakeOverdueRepo.recordedQueries.last['vaccineName'],
        'Polio (bOPV)',
      );

      // Select Facility
      await tester.tap(
        find.byKey(const Key('overdue_filter_facility_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Puskesmas Dolo').last);
      await tester.pumpAndSettle();

      expect(fakeOverdueRepo.recordedQueries.last['facilityId'], 'fac_2');
    });

    testWidgets(
      'Wilayah picker expandable panel updates wilayahId and resets properly',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeOverdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 15,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          createTestApp(overdueRepository: fakeOverdueRepo),
        );
        await tester.pumpAndSettle();

        // Toggle filters panel open
        await tester.tap(find.byKey(const Key('overdue_filter_toggle_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('overdue_advanced_filters_panel')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('overdue_wilayah_picker_provinsi')),
          findsOneWidget,
        );

        // Cascade selections to leaf
        await tester.tap(
          find.byKey(const Key('overdue_wilayah_picker_provinsi')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('SULAWESI TENGAH').last);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('overdue_wilayah_picker_kabupaten_kota')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('KABUPATEN SIGI').last);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('overdue_wilayah_picker_kecamatan')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('KECAMATAN DOLO').last);
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('overdue_wilayah_picker_desa_kelurahan')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('KABOBONA').last);
        await tester.pumpAndSettle();

        // Wilayah leaf selected
        expect(
          fakeOverdueRepo.recordedQueries.last['wilayahId'],
          'wil_desa_kabobona',
        );

        // Close sheet then Clear Filters button resets Wilayah
        await tester.tap(find.byKey(const Key('overdue_filter_sheet_apply')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('overdue_filter_clear_all')));
        await tester.pumpAndSettle();

        expect(fakeOverdueRepo.recordedQueries.last['wilayahId'], isNull);
      },
    );

    testWidgets('Clear Filters button resets all active filters', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 1,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      // Set overdueRange and sex filters
      await tester.tap(
        find.byKey(const Key('filter_chip_range_over_3_months')),
      );
      await tester.pumpAndSettle();

      // Clear Filters chip appears
      expect(find.byKey(const Key('overdue_filter_clear_all')), findsOneWidget);
      await tester.tap(find.byKey(const Key('overdue_filter_clear_all')));
      await tester.pumpAndSettle();

      expect(fakeOverdueRepo.recordedQueries.last['overdueRange'], isNull);
      expect(fakeOverdueRepo.recordedQueries.last['sex'], isNull);
    });

    testWidgets('distinguishes empty in scope vs empty with active filters', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: const OverdueListResponse(
          items: [],
          total: 0,
          page: 1,
          pageSize: 15,
          totalPages: 0,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      // 1. Without active filters: "No overdue children in scope"
      expect(
        find.byKey(const Key('overdue_roster_empty_in_scope')),
        findsOneWidget,
      );
      expect(find.text('No overdue children in scope'), findsOneWidget);

      // 2. Set search filter to trigger empty filtered state
      await tester.enterText(
        find.byKey(const Key('overdue_search_input')),
        'Nonexistent Child',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('overdue_roster_empty_filtered')),
        findsOneWidget,
      );
      expect(find.text('No matches for active filters'), findsOneWidget);
      expect(
        find.byKey(const Key('empty_state_clear_filters_button')),
        findsOneWidget,
      );

      // Tap clear in empty state
      await tester.tap(
        find.byKey(const Key('empty_state_clear_filters_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('overdue_roster_empty_in_scope')),
        findsOneWidget,
      );
    });

    testWidgets('error state shows error message and retry button re-queries', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        shouldFail: true,
        failureException: Exception('Backend network unreachable'),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('overdue_roster_error')), findsOneWidget);
      expect(find.text('Failed to load overdue roster'), findsOneWidget);
      expect(
        find.text('Something went wrong. Please try again.'),
        findsOneWidget,
      );

      // Now fix the failure and tap retry
      fakeOverdueRepo.shouldFail = false;
      fakeOverdueRepo.overdueResponse = OverdueListResponse(
        items: [sampleChild1],
        total: 1,
        page: 1,
        pageSize: 15,
        totalPages: 1,
        hasNextPage: false,
        hasPreviousPage: false,
      );

      await tester.tap(find.byKey(const Key('overdue_roster_retry_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('overdue_card_child_1')), findsOneWidget);
    });

    testWidgets('pagination controls update page in repository query', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final fakeOverdueRepo = FakeOverdueRepository(
        overdueResponse: OverdueListResponse(
          items: [sampleChild1],
          total: 30,
          page: 1,
          pageSize: 15,
          totalPages: 2,
          hasNextPage: true,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestApp(overdueRepository: fakeOverdueRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('/ 2'), findsOneWidget);
      expect(find.text('15 / page'), findsOneWidget);

      // Next page
      await tester.tap(find.byKey(const Key('overdue_pagination_next_button')));
      await tester.pumpAndSettle();

      expect(fakeOverdueRepo.recordedQueries.last['page'], 2);

      // Change page size
      await tester.tap(
        find.byKey(const Key('overdue_pagination_page_size_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('25 / page').last);
      await tester.pumpAndSettle();

      expect(fakeOverdueRepo.recordedQueries.last['pageSize'], 25);
      expect(fakeOverdueRepo.recordedQueries.last['page'], 1);
    });
    testWidgets('renders Forui FScaffold and FCircularProgress while loading', (
      tester,
    ) async {
      final completer = Completer<OverdueListResponse>();
      final repo = _PendingOverdueRepository(completer.future);
      await tester.pumpWidget(createTestApp(overdueRepository: repo));
      await tester.pump();

      expect(find.byType(FScaffold), findsOneWidget);
      expect(find.byType(FCircularProgress), findsOneWidget);

      completer.complete(
        const OverdueListResponse(
          items: [],
          total: 0,
          page: 1,
          pageSize: 15,
          totalPages: 1,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );
      await tester.pumpAndSettle();
    });

    testWidgets(
      'renders cleanly with no overflow at 400, 700, 1000, and 1400px',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        tester.view.devicePixelRatio = 1.0;

        final repo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleChild1, sampleChild2],
            total: 2,
            page: 1,
            pageSize: 15,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 900);
          await tester.pumpWidget(createTestApp(overdueRepository: repo));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          if (width < 840) {
            expect(
              find.byKey(const Key('overdue_compact_list')),
              findsOneWidget,
            );
          } else {
            expect(
              find.byKey(const Key('overdue_expanded_table')),
              findsOneWidget,
            );
          }
        }
      },
    );
  });
}

class _PendingOverdueRepository extends FakeOverdueRepository {
  _PendingOverdueRepository(this._future);

  final Future<OverdueListResponse> _future;

  @override
  Future<OverdueListResponse> getOverdue({
    int page = 1,
    int pageSize = 15,
    String? search,
    OverdueRange? overdueRange,
    String? vaccineName,
    String? facilityId,
    String? wilayahId,
    ChildSex? sex,
    DateTime? asOf,
  }) => _future;
}

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this._initial);
  final SessionState _initial;

  @override
  SessionState build() => _initial;
}
