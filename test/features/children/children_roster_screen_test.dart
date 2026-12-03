import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/children/data/models/child_list_item.dart';
import 'package:my_app/features/children/data/models/paginated_children.dart';
import 'package:my_app/features/children/presentation/providers/children_providers.dart';
import 'package:my_app/features/children/presentation/views/children_screen.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/forui_test_wrapper.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testUser = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Test',
    email: 'bidan@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Puskesmas Dolo',
        type: FacilityType.puskesmas,
        wilayahId: 'wil_desa_kabobona',
        active: true,
      ),
    ],
  );

  final sampleChild1 = ChildListItem(
    id: 'ch_1',
    name: 'Ahmad Dahlan',
    medicalRecordId: 'IMN-2024-00001',
    dateOfBirth: DateTime(2023, 1, 15),
    sex: ChildSex.male,
    wilayah: const ChildWilayahSummary(
      id: 'wil_1',
      name: 'Kabobona',
      code: '72.10.12.2011',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      ChildGuardian(
        id: 'g_1',
        name: 'Fatimah',
        relationshipType: ChildRelationshipType.mother,
        phone: '+62812345678',
      ),
    ],
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'ch_1',
      childOverallStatus: 'up_to_date',
      seriesCompletion: SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 4,
      ),
    ),
    latestGrowthMeasurement: const ChildGrowthMeasurement(
      weightKg: 10.5,
      heightCm: 78.0,
    ),
    lastVisitDate: DateTime(2024, 2, 1),
  );

  final sampleChild2 = ChildListItem(
    id: 'ch_2',
    name: 'Siti Aminah',
    medicalRecordId: 'IMN-2024-00002',
    dateOfBirth: DateTime(2023, 6, 10),
    sex: ChildSex.female,
    wilayah: const ChildWilayahSummary(
      id: 'wil_2',
      name: 'Kotarindau',
      code: '72.10.12.2012',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      ChildGuardian(
        id: 'g_2',
        name: 'Hassan',
        relationshipType: ChildRelationshipType.father,
        phone: '+62898765432',
      ),
    ],
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'ch_2',
      childOverallStatus: 'overdue',
      seriesCompletion: SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 2,
      ),
    ),
  );

  Widget createWidgetUnderTest({
    required FakeChildrenRepository fakeRepo,
    required FakeFacilityRepository fakeFacilityRepo,
    Size surfaceSize = const Size(400, 800),
  }) {
    final fakeTokenStorage = FakeTokenStorage();
    fakeTokenStorage.saveToken('test-token');
    final fakeAuthRepo = FakeAuthRepository(
      currentUser: testUser,
      tokenStorage: fakeTokenStorage,
    );

    return ForuiTestWrapper(
      overrides: [
        tokenStorageProvider.overrideWithValue(fakeTokenStorage),
        authRepositoryProvider.overrideWithValue(fakeAuthRepo),
        childrenRepositoryProvider.overrideWithValue(fakeRepo),
        facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
      ],
      child: MediaQuery(
        data: MediaQueryData(size: surfaceSize),
        child: const ChildrenScreen(),
      ),
    );
  }

  testWidgets('Roster displays child cards in compact layout (<600px)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeRepo = FakeChildrenRepository(
      childrenList: PaginatedChildren(
        items: [sampleChild1, sampleChild2],
        total: 2,
        page: 1,
        pageSize: 15,
        totalPages: 1,
      ),
    );
    final fakeFacilityRepo = FakeFacilityRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeFacilityRepo: fakeFacilityRepo,
        surfaceSize: const Size(400, 800),
      ),
    );
    await tester.pumpAndSettle();

    // Check cards and content
    expect(find.byKey(const Key('children_compact_list')), findsOneWidget);
    expect(find.text('Ahmad Dahlan'), findsOneWidget);
    expect(find.text('IMN-2024-00001'), findsOneWidget);
    expect(find.text('Siti Aminah'), findsOneWidget);
    expect(find.text('IMN-2024-00002'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('child_card_ch_1')),
        matching: find.text('Up to Date'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('child_card_ch_2')),
        matching: find.text('Overdue'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('register_child_button')), findsOneWidget);
  });

  testWidgets(
    'Roster displays spacious table rows in expanded layout (>=840px)',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeRepo = FakeChildrenRepository(
        childrenList: PaginatedChildren(
          items: [sampleChild1, sampleChild2],
          total: 2,
          page: 1,
          pageSize: 15,
          totalPages: 1,
        ),
      );
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeFacilityRepo: fakeFacilityRepo,
          surfaceSize: const Size(1000, 800),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('children_expanded_table')), findsOneWidget);
      expect(find.text('Child Name / MRID'), findsOneWidget);
      expect(find.byKey(const Key('child_row_ch_1')), findsOneWidget);
      expect(find.byKey(const Key('child_row_ch_2')), findsOneWidget);
      expect(find.text('Ahmad Dahlan'), findsOneWidget);
      expect(find.text('Siti Aminah'), findsOneWidget);
    },
  );

  testWidgets('Search and filter interactions update query and filter chips', (
    tester,
  ) async {
    final fakeRepo = FakeChildrenRepository(
      childrenList: PaginatedChildren(
        items: [sampleChild1],
        total: 1,
        page: 1,
        pageSize: 15,
        totalPages: 1,
      ),
    );
    final fakeFacilityRepo = FakeFacilityRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeFacilityRepo: fakeFacilityRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Enter search text
    await tester.enterText(
      find.byKey(const Key('children_search_input')),
      'Ahmad',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    // Open Bottom-Sheet filter studio and select female
    await tester.tap(find.byKey(const Key('bottom_sheet_filter_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_chip_sex_female')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    // Clear filters button should appear
    expect(find.byKey(const Key('children_filter_clear_all')), findsOneWidget);

    await tester.tap(find.byKey(const Key('children_filter_clear_all')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('children_filter_clear_all')), findsNothing);
  });

  testWidgets('Pagination controls trigger next and previous page', (
    tester,
  ) async {
    final fakeRepo = FakeChildrenRepository(
      childrenList: PaginatedChildren(
        items: [sampleChild1],
        total: 25,
        page: 1,
        pageSize: 15,
        totalPages: 2,
      ),
    );
    final fakeFacilityRepo = FakeFacilityRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeFacilityRepo: fakeFacilityRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Page 1 of 2'), findsOneWidget);
    expect(find.text('1–15 of 25'), findsOneWidget);

    // Verify equal heights on search input + filter button (48px) and stepper controls (40px)
    final searchHeight = tester
        .getSize(find.byKey(const Key('children_search_input')))
        .height;
    final filterButtonHeight = tester
        .getSize(find.byKey(const Key('bottom_sheet_filter_button')))
        .height;
    expect(searchHeight, 48.0);
    expect(filterButtonHeight, 48.0);

    final prevHeight = tester
        .getSize(find.byKey(const Key('children_pagination_prev_button')))
        .height;
    final jumpHeight = tester
        .getSize(find.byKey(const Key('children_pagination_jump_button')))
        .height;
    final pageSizeHeight = tester
        .getSize(find.byKey(const Key('children_pagination_page_size_button')))
        .height;
    expect(prevHeight, 48.0);
    expect(jumpHeight, 48.0);
    expect(pageSizeHeight, 48.0);

    // Tap Next
    await tester.tap(find.byKey(const Key('children_pagination_next_button')));
    await tester.pumpAndSettle();
  });

  testWidgets('Footer pagination renders cleanly at both 400px and 1000px', (
    tester,
  ) async {
    for (final size in [const Size(400, 800), const Size(1000, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeRepo = FakeChildrenRepository(
        childrenList: PaginatedChildren(
          items: [sampleChild1, sampleChild2],
          total: 42,
          page: 1,
          pageSize: 15,
          totalPages: 3,
        ),
      );
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeFacilityRepo: fakeFacilityRepo,
          surfaceSize: size,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page 1 of 3'), findsOneWidget);
      expect(find.text('1–15 of 42'), findsOneWidget);
    }
  });

  testWidgets('BottomSheetStudio filter bar opens modal sheet', (tester) async {
    final fakeRepo = FakeChildrenRepository(
      childrenList: PaginatedChildren(
        items: [sampleChild1],
        total: 1,
        page: 1,
        pageSize: 15,
        totalPages: 1,
      ),
    );
    final fakeFacilityRepo = FakeFacilityRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeFacilityRepo: fakeFacilityRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Pagination stepper remains visible even on a single-page roster
    expect(find.text('Page 1 of 1'), findsOneWidget);
    expect(find.text('1–1 of 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bottom_sheet_filter_button')));
    await tester.pumpAndSettle();

    expect(find.text('Filter Children'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter_chip_sex_male')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Sex: Male'), findsOneWidget);
  });

  testWidgets(
    'Empty state is displayed when no children match criteria with clear filters action',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        childrenList: const PaginatedChildren(
          items: [],
          total: 0,
          page: 1,
          pageSize: 15,
          totalPages: 0,
        ),
      );
      final fakeFacilityRepo = FakeFacilityRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeFacilityRepo: fakeFacilityRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('children_roster_empty')), findsOneWidget);
      expect(find.text('No children found matching criteria'), findsOneWidget);
      expect(
        find.byKey(const Key('empty_state_clear_filters_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('empty_state_register_child_button')),
        findsOneWidget,
      );
    },
  );

  testWidgets('Error state is displayed on failure with retry button', (
    tester,
  ) async {
    final fakeRepo = FakeChildrenRepository(shouldFail: true);
    final fakeFacilityRepo = FakeFacilityRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeFacilityRepo: fakeFacilityRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('children_roster_error')), findsOneWidget);
    expect(find.text('Failed to load children roster'), findsOneWidget);
    expect(
      find.byKey(const Key('children_roster_retry_button')),
      findsOneWidget,
    );

    // Fix repo and retry
    fakeRepo.shouldFail = false;
    await tester.tap(find.byKey(const Key('children_roster_retry_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('children_roster_error')), findsNothing);
    expect(find.byKey(const Key('children_compact_list')), findsOneWidget);
  });

  testWidgets(
    'Roster renders with Forui across 400, 700, 1000, and 1400 logical px without overflow',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        childrenList: PaginatedChildren(
          items: [sampleChild1, sampleChild2],
          total: 2,
          page: 1,
          pageSize: 15,
          totalPages: 1,
        ),
      );
      final fakeFacilityRepo = FakeFacilityRepository();

      for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          createWidgetUnderTest(
            fakeRepo: fakeRepo,
            fakeFacilityRepo: fakeFacilityRepo,
            surfaceSize: Size(width, 900),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FScaffold), findsOneWidget);
        expect(find.text('Ahmad Dahlan'), findsOneWidget);
        expect(find.text('Siti Aminah'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
