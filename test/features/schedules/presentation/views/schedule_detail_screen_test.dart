import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/features/schedules/presentation/views/schedule_detail_screen.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/posyandu_schedules_repository.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';

import '../../../../helpers/fake_posyandu_schedules_repository.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget buildTestWidget({
    required FakePosyanduSchedulesRepository repository,
    String initialScheduleId = 'sch_fake_1',
    CurrentUser? currentUser,
    double width = 400,
    double height = 900,
    List<String>? pushedRoutes,
  }) {
    final effectiveUser =
        currentUser ??
        const CurrentUser(
          id: 'usr_staff_1',
          name: 'Bidan Siti',
          email: 'siti@posyandu.id',
          role: UserRole.staff,
          status: UserStatus.active,
        );

    final router = GoRouter(
      initialLocation: '/schedules/$initialScheduleId',
      routes: [
        GoRoute(
          path: '/schedules',
          builder: (context, state) =>
              const Scaffold(body: Text('Schedules List Screen')),
          routes: [
            GoRoute(
              path: ':id',
              builder: (context, state) {
                final id = state.pathParameters['id'] ?? '';
                return ScheduleDetailScreen(scheduleId: id);
              },
            ),
          ],
        ),
        GoRoute(
          path: '/children/:id',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            pushedRoutes?.add('/children/$id');
            return Scaffold(body: Text('Child Detail Screen: $id'));
          },
          routes: [
            GoRoute(
              path: 'visits/new',
              builder: (context, state) {
                final id = state.pathParameters['id'] ?? '';
                pushedRoutes?.add('/children/$id/visits/new');
                return Scaffold(body: Text('New Visit Screen: $id'));
              },
            ),
          ],
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        sessionProvider.overrideWith(
          () => TestSessionNotifier(SessionAuthenticated(effectiveUser)),
        ),
        posyanduSchedulesRepositoryProvider.overrideWithValue(repository),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => FTheme(
          data: AppTheme.buildForui(ColorThemeId.sage),
          child: FToaster(child: child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }

  group('ScheduleDetailScreen Tests', () {
    late FakePosyanduSchedulesRepository fakeRepo;

    setUp(() {
      fakeRepo = FakePosyanduSchedulesRepository();
    });

    testWidgets(
      'Renders complete session logistics header without edit/create controls',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        // Verify facility logistics
        expect(find.text('Posyandu Schedule Detail'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.textContaining('POS-001'), findsOneWidget);
        expect(find.textContaining('Desa Kabobona'), findsOneWidget);
        expect(find.text('Jl. Kenanga No. 1'), findsOneWidget);
        expect(find.text('6 Nov 2026'), findsOneWidget);
        expect(find.text('08:00 – 11:00'), findsOneWidget);
        expect(find.text('Staff: Bidan Siti'), findsOneWidget);
        expect(find.text('Morning session notes'), findsOneWidget);

        // Verify attendance and dose counts
        expect(
          find.text('1 / 3'),
          findsOneWidget,
        ); // servedChildrenCount / eligibleChildrenCount
        expect(find.text('Children Served'), findsOneWidget);
        expect(find.text('4'), findsOneWidget); // totalSuggestedDoses
        expect(find.text('Total Doses'), findsOneWidget);

        // Zero edit / delete / add controls
        expect(find.text('Edit Schedule'), findsNothing);
        expect(find.text('Delete Schedule'), findsNothing);
        expect(find.text('Add Child'), findsNothing);
        expect(find.byIcon(Icons.edit), findsNothing);
        expect(find.byIcon(Icons.delete), findsNothing);
      },
    );

    testWidgets(
      'Cold-chain vaccine summary renders vaccine metrics or empty state',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        expect(find.text('Vaccine Preparation'), findsOneWidget);
        expect(find.text('Polio 1'), findsWidgets);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('pending'), findsOneWidget);
        expect(find.text('2 / 5'), findsOneWidget);
        expect(find.text('done'), findsOneWidget);

        // Verify empty vaccine summary
        fakeRepo.scheduleDetailResponse = FakePosyanduSchedulesRepository
            .defaultDetail
            .copyWith(vaccineSummary: []);
        await tester.pumpWidget(
          buildTestWidget(
            repository: fakeRepo,
            initialScheduleId: 'sch_empty_vac',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('No vaccine dose preparation required for this session.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Staff conflicts banner displays conditionally and navigates on tap',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        // Default has conflict
        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('staff_conflicts_banner')), findsOneWidget);
        expect(
          find.textContaining('Bidan Siti is also assigned to Posyandu Mawar'),
          findsOneWidget,
        );

        // Tap conflict to navigate to conflicting schedule
        await tester.tap(
          find.textContaining('Bidan Siti is also assigned to Posyandu Mawar'),
        );
        await tester.pumpAndSettle();

        expect(fakeRepo.lastRequestedScheduleId, 'sch_conflict_1');

        // Now set empty conflicts -> banner is hidden
        fakeRepo.scheduleDetailResponse = FakePosyanduSchedulesRepository
            .defaultDetail
            .copyWith(staffConflicts: []);
        await tester.pumpWidget(
          buildTestWidget(
            repository: fakeRepo,
            initialScheduleId: 'sch_no_conflict',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('staff_conflicts_banner')), findsNothing);
      },
    );

    testWidgets(
      'Client-side filtering by status and search on eligible children roster',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
        await tester.pumpAndSettle();

        // All 3 children visible initially
        expect(find.text('Ahmad Dahlan'), findsOneWidget);
        expect(find.text('Nur Aini'), findsOneWidget);
        expect(find.text('Bayu Pratama'), findsOneWidget);

        // Scroll until Filter button is visible and verify matched height with search field
        await tester.scrollUntilVisible(
          find.byKey(const Key('eligible_filter_button')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        final searchHeight = tester
            .getSize(
              find.descendant(
                of: find.byKey(const Key('eligible_search_field')),
                matching: find.byType(InputDecorator),
              ),
            )
            .height;
        final filterBtnHeight = tester
            .getSize(find.byKey(const Key('eligible_filter_button')))
            .height;
        expect(
          searchHeight,
          closeTo(filterBtnHeight, 1.0),
          reason:
              'Visible search InputDecorator ($searchHeight) should match Filter button ($filterBtnHeight)',
        );

        // Open bottom sheet (compact) and verify it hugs its content height
        await tester.tap(find.byKey(const Key('eligible_filter_button')));
        await tester.pumpAndSettle();
        final sheetHeight = tester
            .getSize(find.byKey(const Key('eligible_filter_sheet_container')))
            .height;
        expect(
          sheetHeight,
          lessThan(900 * 0.7),
          reason: 'Bottom sheet should hug content height instead of expanding',
        );

        // Select Pending and verify live Apply count
        await tester.tap(
          find.byKey(const Key('eligible_filter_status_pending')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Apply (1)'), findsOneWidget);
        await tester.tap(find.byKey(const Key('eligible_filter_sheet_apply')));
        await tester.pumpAndSettle();

        expect(find.text('Ahmad Dahlan'), findsOneWidget);
        expect(find.text('Nur Aini'), findsNothing);
        expect(find.text('Bayu Pratama'), findsNothing);
        expect(
          find.byKey(const Key('eligible_active_chip_status')),
          findsOneWidget,
        );

        // Open sheet again and switch to Served
        await tester.tap(find.byKey(const Key('eligible_filter_button')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('eligible_filter_status_served')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Apply (1)'), findsOneWidget);
        await tester.tap(find.byKey(const Key('eligible_filter_sheet_apply')));
        await tester.pumpAndSettle();
        expect(find.text('Ahmad Dahlan'), findsNothing);
        expect(find.text('Nur Aini'), findsNothing);
        expect(find.text('Bayu Pratama'), findsOneWidget);

        // Dismiss active status chip to restore all children
        await tester.tap(find.byKey(const Key('eligible_active_chip_status')));
        await tester.pumpAndSettle();
        expect(find.text('Ahmad Dahlan'), findsOneWidget);
        expect(find.text('Nur Aini'), findsOneWidget);
        expect(find.text('Bayu Pratama'), findsOneWidget);

        // Search by child name
        await tester.enterText(find.byType(TextField), 'Nur');
        await tester.pumpAndSettle();
        expect(find.text('Ahmad Dahlan'), findsNothing);
        expect(find.text('Nur Aini'), findsOneWidget);
        expect(find.text('Bayu Pratama'), findsNothing);

        // Clear search
        await tester.tap(find.byKey(const Key('eligible_search_clear_button')));
        await tester.pumpAndSettle();
        expect(find.text('Ahmad Dahlan'), findsOneWidget);
        expect(find.text('Nur Aini'), findsOneWidget);
        expect(find.text('Bayu Pratama'), findsOneWidget);

        // Search with zero matches shows empty filter state
        await tester.enterText(find.byType(TextField), 'Zzzzz');
        await tester.pumpAndSettle();
        expect(
          find.text('No children match the active search or status filter.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Tapping eligible child opens detail sheet and navigates to detail or new visit',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final pushedRoutes = <String>[];
        await tester.pumpWidget(
          buildTestWidget(repository: fakeRepo, pushedRoutes: pushedRoutes),
        );
        await tester.pumpAndSettle();

        // Scroll until Ahmad Dahlan card is visible and tap to open sheet
        await tester.scrollUntilVisible(
          find.text('Ahmad Dahlan'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ahmad Dahlan'));
        await tester.pumpAndSettle();

        // Sheet displays Child Detail and Record Visit actions
        expect(find.byKey(const Key('child_detail_child_1')), findsOneWidget);
        expect(find.byKey(const Key('record_visit_child_1')), findsOneWidget);

        await tester.tap(find.byKey(const Key('child_detail_child_1')));
        await tester.pumpAndSettle();

        expect(pushedRoutes, contains('/children/child_1'));
        expect(find.text('Child Detail Screen: child_1'), findsOneWidget);
      },
    );

    testWidgets(
      'Tapping Record Visit in eligible child sheet pushes /children/:id/visits/new',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final pushedRoutes = <String>[];
        await tester.pumpWidget(
          buildTestWidget(repository: fakeRepo, pushedRoutes: pushedRoutes),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Ahmad Dahlan'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ahmad Dahlan'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('record_visit_child_1')));
        await tester.pumpAndSettle();

        expect(pushedRoutes, contains('/children/child_1/visits/new'));
        expect(find.text('New Visit Screen: child_1'), findsOneWidget);
      },
    );

    testWidgets('Error state renders friendly message with retry button', (
      tester,
    ) async {
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        'Schedule not found',
        code: AppErrorCode.notFound,
      );

      await tester.pumpWidget(buildTestWidget(repository: fakeRepo));
      await tester.pumpAndSettle();

      expect(
        find.text('The requested record could not be found.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FButton, 'Retry'), findsOneWidget);

      // Tap retry after restoring success
      fakeRepo.shouldFail = false;
      await tester.tap(find.widgetWithText(FButton, 'Retry'));
      await tester.pumpAndSettle();

      expect(find.text('Posyandu Melati'), findsOneWidget);
    });

    testWidgets(
      'Responsive switch: cards at 400 and 700 px, table at 1000 and 1400 px',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            buildTestWidget(repository: fakeRepo, width: width),
          );
          await tester.pumpAndSettle();

          if (width < 840) {
            expect(
              find.text('Child Name & ID'),
              findsNothing,
              reason: 'At width $width, table header should NOT exist',
            );
            expect(
              find.text('Ahmad Dahlan'),
              findsOneWidget,
              reason: 'At width $width, child card should render',
            );
          } else {
            expect(
              find.text('Child Name & ID'),
              findsOneWidget,
              reason: 'At width $width, table header should exist',
            );
            expect(
              find.text('Ahmad Dahlan'),
              findsOneWidget,
              reason: 'At width $width, table row should render',
            );
          }
        }
      },
    );

    testWidgets('Suggested dose badge renders tooltip with due date', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        buildTestWidget(repository: fakeRepo, width: 400),
      );
      await tester.pumpAndSettle();

      final tooltipFinder = find.byType(FTooltip);
      expect(tooltipFinder, findsWidgets);
    });

    testWidgets(
      'Wide viewport opens filter sheet with urgency filter and reset',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildTestWidget(repository: fakeRepo, width: 1000),
        );
        await tester.pumpAndSettle();

        // Verify search input and filter button have equal height
        final searchHeight = tester
            .getSize(find.byKey(const Key('eligible_search_field')))
            .height;
        final filterHeight = tester
            .getSize(find.byKey(const Key('eligible_filter_button')))
            .height;
        expect(filterHeight, equals(searchHeight));

        await tester.tap(find.byKey(const Key('eligible_filter_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('eligible_filter_sheet_container')),
          findsOneWidget,
        );

        await tester.ensureVisible(
          find.byKey(const Key('eligible_filter_urgency_overdue')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('eligible_filter_urgency_overdue')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('eligible_filter_sheet_apply')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('eligible_active_chip_urgency')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('eligible_filter_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('eligible_filter_sheet_reset')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('eligible_filter_sheet_apply')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('eligible_active_chip_urgency')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Compact card renders guardian relationship when guardianName is null',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        final customDetail = FakePosyanduSchedulesRepository.defaultDetail
            .copyWith(
              eligibleChildren: [
                EligibleChild(
                  id: 'elig_no_guardian_name',
                  name: 'Anak Mandiri',
                  gender: 'MALE',
                  guardianName: null,
                  guardianPhone: '0811223344',
                  guardianRelationship: 'Father',
                  suggestedDoses: [],
                ),
              ],
            );
        fakeRepo.scheduleDetailResponse = customDetail;

        await tester.pumpWidget(
          buildTestWidget(repository: fakeRepo, width: 400),
        );
        await tester.pumpAndSettle();

        expect(find.text('Father'), findsOneWidget);
      },
    );
  });
}
