import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart'
    show
        CircularProgressIndicator,
        ElevatedButton,
        FilledButton,
        IconButton,
        Scaffold;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import '../../helpers/forui_test_wrapper.dart';

import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/home/presentation/home_page.dart';
import 'package:aldol/features/home/presentation/widgets/dashboard_kpi_card.dart';
import 'package:aldol/features/home/presentation/widgets/no_facilities_warning_banner.dart';
import 'package:aldol/features/home/presentation/widgets/recent_children_preview_card.dart';
import 'package:aldol/features/home/presentation/widgets/top_overdue_preview_card.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/models/paginated_children.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/widgets/child_card.dart';
import 'package:aldol/shared/widgets/child_card_header.dart';
import 'package:aldol/shared/widgets/initials_avatar.dart';
import 'package:aldol/shared/widgets/status_badge.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_overdue_repository.dart';
import '../../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testStaffUser = CurrentUser(
    id: 'user_staff_1',
    name: 'Nurse Ratna',
    email: 'ratna@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Posyandu Mawar',
        type: FacilityType.posyandu,
      ),
    ],
  );

  const testStaffNoFacilities = CurrentUser(
    id: 'user_staff_0',
    name: 'Staff No Facility',
    email: 'nofac@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [],
  );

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
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Polio 2',
        doseNumber: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
  );

  testWidgets(
    'both previews show initials and status on a narrow dark screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ForuiTestWrapper(
          colorTheme: ColorThemeId.obsidian,
          locale: const Locale('id'),
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TopOverduePreviewCard(
                    overdueChildren: [sampleOverdueChild1],
                    totalOverdueCount: 1,
                  ),
                  RecentChildrenPreviewCard(children: [sampleChild1]),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final headers = find.byType(ChildCardHeader);
      expect(
        find.descendant(of: headers, matching: find.byType(InitialsAvatar)),
        findsNWidgets(2),
      );
      expect(find.text('BS'), findsOneWidget);
      expect(find.text('AD'), findsOneWidget);
      expect(find.text('25h terlambat'), findsOneWidget);
      expect(
        tester
            .widgetList<StatusBadge>(find.byType(StatusBadge))
            .map((badge) => badge.type),
        [StatusBadgeType.overdue, StatusBadgeType.upToDate],
      );
      expect(tester.takeException(), isNull);
    },
  );

  Widget createTestWidget({
    required FakeChildrenRepository childrenRepo,
    required FakeOverdueRepository overdueRepo,
    CurrentUser currentUser = testStaffUser,
    double width = 800,
    double height = 900,
  }) {
    final tokenStorage = FakeTokenStorage(accessToken: 'mock_token');
    final authRepo = FakeAuthRepository(
      tokenStorage: tokenStorage,
      currentUser: currentUser,
    );

    return ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(authRepo),
        childrenRepositoryProvider.overrideWithValue(childrenRepo),
        overdueRepositoryProvider.overrideWithValue(overdueRepo),
      ],
      child: ForuiTestWrapper(
        child: MediaQuery(
          data: MediaQueryData(size: Size(width, height)),
          child: const HomePage(),
        ),
      ),
    );
  }

  group('Field Dashboard KPI Summary & Semantic Tone', () {
    testWidgets(
      'renders KPI cards with correct counts and overdue danger tone when > 0',
      (tester) async {
        final childrenRepo = FakeChildrenRepository(
          childrenList: PaginatedChildren(
            items: [sampleChild1],
            total: 42,
            page: 1,
            pageSize: 5,
            totalPages: 9,
          ),
        );

        final overdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleOverdueChild1],
            total: 7,
            page: 1,
            pageSize: 5,
            totalPages: 2,
            hasNextPage: true,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
          ),
        );
        await tester.pumpAndSettle();

        // Verify KPI counts (scoped to each KPI card to avoid calendar day numbers)
        expect(find.text('Total Children'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('kpi_total_children')),
            matching: find.text('42'),
          ),
          findsOneWidget,
        );

        expect(find.text('Overdue Children'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('kpi_overdue_children')),
            matching: find.text('7'),
          ),
          findsOneWidget,
        );

        expect(find.text('Assigned Facilities'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('kpi_assigned_facilities')),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );

        // Verify Overdue KPI Card uses ClinicalStatusColors.overdue
        final overdueKpiCard = tester.widget<DashboardKpiCard>(
          find.byKey(const Key('kpi_overdue_children')),
        );
        expect(
          overdueKpiCard.valueColor,
          AppTheme.buildForui(ColorThemeId.sage)
              .extension<ClinicalStatusColors>()
              .overdue,
        );
      },
    );

    testWidgets(
      'displays warning banner when Staff user has 0 assigned facilities',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            currentUser: testStaffNoFacilities,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NoFacilitiesWarningBanner), findsOneWidget);
        expect(
          find.text(
            'No assigned facilities. Please contact an administrator to assign a facility to your account.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'hides warning banner when Staff user has >= 1 assigned facilities',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
            currentUser: testStaffUser,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NoFacilitiesWarningBanner), findsNothing);
      },
    );
  });

  group('Field Dashboard Previews & Zero-State Celebrations', () {
    testWidgets(
      'renders top overdue preview items and recent children preview',
      (tester) async {
        final childrenRepo = FakeChildrenRepository(
          childrenList: PaginatedChildren(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );

        final overdueRepo = FakeOverdueRepository(
          overdueResponse: OverdueListResponse(
            items: [sampleOverdueChild1],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TopOverduePreviewCard), findsOneWidget);
        expect(find.byKey(const Key("overdue_card_ch_ov_1")), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);
        expect(find.text('25d overdue'), findsOneWidget);
        expect(find.textContaining('Polio 2'), findsOneWidget);
        expect(
          find.byKey(const Key('view_all_overdue_button')),
          findsOneWidget,
        );

        // Recent Children preview card reuses ChildCard
        expect(find.byType(RecentChildrenPreviewCard), findsOneWidget);
        expect(find.byType(ChildCard), findsOneWidget);
        expect(find.text('Ahmad Dahlan'), findsOneWidget);
        expect(find.text('Desa Kabobona'), findsNWidgets(2));
        expect(find.text('No guardian'), findsOneWidget);
        expect(find.text('Up to Date'), findsOneWidget);
        expect(
          find.byKey(const Key('view_all_children_button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders celebratory zero-overdue state when overdue count is 0',
      (tester) async {
        final childrenRepo = FakeChildrenRepository(
          childrenList: PaginatedChildren(
            items: [sampleChild1],
            total: 1,
            page: 1,
            pageSize: 5,
            totalPages: 1,
          ),
        );

        final overdueRepo = FakeOverdueRepository(
          overdueResponse: const OverdueListResponse(
            items: [],
            total: 0,
            page: 1,
            pageSize: 5,
            totalPages: 0,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('All Immunizations Up to Date!'), findsOneWidget);
        expect(
          find.text(
            'No children in your catchment area are currently overdue for vaccinations.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('renders empty state when no children exist in catchment', (
      tester,
    ) async {
      final childrenRepo = FakeChildrenRepository(
        childrenList: const PaginatedChildren(
          items: [],
          total: 0,
          page: 1,
          pageSize: 5,
          totalPages: 0,
        ),
      );

      final overdueRepo = FakeOverdueRepository(
        overdueResponse: const OverdueListResponse(
          items: [],
          total: 0,
          page: 1,
          pageSize: 5,
          totalPages: 0,
          hasNextPage: false,
          hasPreviousPage: false,
        ),
      );

      await tester.pumpWidget(
        createTestWidget(childrenRepo: childrenRepo, overdueRepo: overdueRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Children Registered'), findsOneWidget);
      expect(
        find.text(
          'Tap "Register Child" to enroll children into the vaccination program.',
        ),
        findsOneWidget,
      );
    });
  });

  group('Field Dashboard Quick Actions & Pull to Refresh', () {
    testWidgets(
      'renders quick action buttons for Scan KMS Card and Register Child',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('quick_action_scan')), findsOneWidget);
        expect(find.byKey(const Key('quick_action_register')), findsOneWidget);
      },
    );

    testWidgets('appbar refresh button triggers dashboard refresh', (
      tester,
    ) async {
      final childrenRepo = FakeChildrenRepository();
      final overdueRepo = FakeOverdueRepository();

      await tester.pumpWidget(
        createTestWidget(childrenRepo: childrenRepo, overdueRepo: overdueRepo),
      );
      await tester.pumpAndSettle();

      final initialGetChildrenCount = childrenRepo.getChildrenCallCount;
      final initialGetOverdueCount = overdueRepo.getOverdueCallCount;

      await tester.tap(find.byKey(const Key('dashboard_refresh_button')));
      await tester.pumpAndSettle();

      expect(
        childrenRepo.getChildrenCallCount,
        greaterThan(initialGetChildrenCount),
      );
      expect(
        overdueRepo.getOverdueCallCount,
        greaterThan(initialGetOverdueCount),
      );
    });

    testWidgets(
      'HomePage uses Forui components with zero Material UI widgets',
      (tester) async {
        final childrenRepo = FakeChildrenRepository();
        final overdueRepo = FakeOverdueRepository();

        await tester.pumpWidget(
          createTestWidget(
            childrenRepo: childrenRepo,
            overdueRepo: overdueRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FScaffold), findsOneWidget);
        expect(find.byType(Scaffold), findsNothing);
        expect(find.byType(IconButton), findsNothing);
        expect(find.byType(ElevatedButton), findsNothing);
        expect(find.byType(FilledButton), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );
  });

  group('Field Dashboard Error State & Immediate Retry', () {
    testWidgets('displays error UI and retries request on button tap', (
      tester,
    ) async {
      final childrenRepo = FakeChildrenRepository(
        shouldFail: true,
        failureException: const AppException(
          'Failed to connect to children roster',
          code: AppErrorCode.networkError,
        ),
      );
      final overdueRepo = FakeOverdueRepository();

      await tester.pumpWidget(
        createTestWidget(childrenRepo: childrenRepo, overdueRepo: overdueRepo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Failed to load field dashboard'), findsOneWidget);
      expect(find.byKey(const Key('dashboard_retry_button')), findsOneWidget);

      // Now fix failure and tap Retry
      childrenRepo.shouldFail = false;
      await tester.tap(find.byKey(const Key('dashboard_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('Total Children'), findsOneWidget);
      expect(find.text('Failed to load field dashboard'), findsNothing);
    });
  });

  group(
    'Field Dashboard Responsive Layouts across 400, 700, 1000, 1400 px',
    () {
      for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
        testWidgets('renders cleanly without overflow at width $width px', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 1000);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final childrenRepo = FakeChildrenRepository(
            childrenList: PaginatedChildren(
              items: [sampleChild1],
              total: 1,
              page: 1,
              pageSize: 5,
              totalPages: 1,
            ),
          );
          final overdueRepo = FakeOverdueRepository(
            overdueResponse: OverdueListResponse(
              items: [sampleOverdueChild1],
              total: 1,
              page: 1,
              pageSize: 5,
              totalPages: 1,
              hasNextPage: false,
              hasPreviousPage: false,
            ),
          );

          await tester.pumpWidget(
            createTestWidget(
              childrenRepo: childrenRepo,
              overdueRepo: overdueRepo,
              width: width,
              height: 1000,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('kpi_total_children')), findsOneWidget);
          expect(find.byKey(const Key('kpi_overdue_children')), findsOneWidget);
          expect(
            find.byKey(const Key('kpi_assigned_facilities')),
            findsOneWidget,
          );
          expect(find.byType(TopOverduePreviewCard), findsOneWidget);
          expect(find.byType(RecentChildrenPreviewCard), findsOneWidget);

          // Verify side-by-side on >= 840 (1000 and 1400), stacked on compact/medium (< 840)
          final overdueCenter = tester.getCenter(
            find.byType(TopOverduePreviewCard),
          );
          final recentCenter = tester.getCenter(
            find.byType(RecentChildrenPreviewCard),
          );

          if (width >= 840) {
            // Horizontal side-by-side: overdue is to the left of recent
            expect(overdueCenter.dx, lessThan(recentCenter.dx));
          } else {
            // Vertical stacked: overdue is above recent
            expect(overdueCenter.dy, lessThan(recentCenter.dy));
          }
        });
      }
    },
  );
}
