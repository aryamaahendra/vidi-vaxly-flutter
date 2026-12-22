import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/scan/presentation/views/scan_screen.dart';
import 'package:aldol/features/scan/presentation/widgets/barcode_scanner_view.dart';
import 'package:aldol/features/scan/presentation/widgets/recent_children_quick_pick.dart';
import 'package:aldol/features/scan/presentation/widgets/triage_not_found_card.dart';
import 'package:aldol/features/scan/presentation/widgets/triage_summary_card.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/clinical_triage.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/paginated_children.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/triage_providers.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/forui_test_wrapper.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Test data fixtures
  final testDob = DateTime(2023, 6, 15);
  final testGrowthDate = DateTime(2024, 2, 10);
  final testVisitDate = DateTime(2024, 1, 20);

  final testTriage = ClinicalTriage(
    id: 'child_123',
    name: 'Aisyah Putri',
    sex: ChildSex.female,
    dateOfBirth: testDob,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    bloodType: ChildBloodType.b,
    contraindications: 'Severe egg allergy (anaphylaxis)',
    disability: 'Cerebral Palsy',
    wilayah: const ChildWilayahSummary(
      id: 'wil_1',
      name: 'Desa Sukamaju',
      code: '32.01.01.2001',
      level: 'DESA',
    ),
    guardians: const [
      TriageGuardian(
        id: 'g_1',
        name: 'Siti Aminah',
        relationship: 'Mother',
        phone: '081234567890',
      ),
    ],
    immunizationStatus: TriageImmunizationStatus(
      childId: 'child_123',
      childOverallStatus: ChildOverallStatus.overdue,
      dosesCompleted: 5,
      seriesCompletion: const SeriesCompletion(
        isComplete: false,
        totalSeries: 10,
        completedSeries: 5,
      ),
      overdueDoses: [
        DoseStatusResult(
          vaccineId: 'v_polio_3',
          vaccineName: 'Polio 3',
          doseNumber: 3,
          status: DoseStatus.overdue,
          recommendedAgeMonths: 4,
          dueDate: DateTime(2023, 10, 15),
        ),
      ],
      dosesDueToday: [
        DoseStatusResult(
          vaccineId: 'v_dpt_3',
          vaccineName: 'DPT-HB-Hib 3',
          doseNumber: 3,
          status: DoseStatus.notYetDue,
          recommendedAgeMonths: 4,
          dueDate: DateTime(2023, 10, 15),
        ),
      ],
    ),
    latestGrowthMeasurement: TriageGrowthMeasurement(
      weightKg: 8.5,
      heightCm: 72.0,
      headCircumferenceCm: 44.0,
      visitDate: testGrowthDate,
    ),
    recentVisits: [
      TriageRecentVisit(
        id: 'v_1',
        visitDate: testVisitDate,
        facilityName: 'Puskesmas Bogor Tengah',
        administeredVaccines: const ['BCG', 'Polio 1'],
      ),
    ],
  );

  final testRecentChildren = PaginatedChildren(
    items: [
      ChildListItem(
        id: 'child_123',
        name: 'Aisyah Putri',
        medicalRecordId: 'IMN-2024-00042',
        dateOfBirth: testDob,
        sex: ChildSex.female,
        wilayah: const ChildWilayahSummary(
          id: 'wil_1',
          name: 'Desa Sukamaju',
          code: '32.01.01.2001',
          level: 'DESA',
        ),
        guardians: const [
          ChildGuardian(
            id: 'g_1',
            name: 'Siti Aminah',
            relationshipType: ChildRelationshipType.mother,
            phone: '081234567890',
          ),
        ],
      ),
    ],
    total: 1,
    page: 1,
    pageSize: 5,
    totalPages: 1,
  );

  final testUserWithFacility = CurrentUser(
    id: 'user_1',
    email: 'midwife@aldol.local',
    name: 'Bidan Dewi',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: const [
      AssignedFacility(
        id: 'fac_1',
        name: 'Puskesmas Bogor Tengah',
        type: FacilityType.puskesmas,
        code: 'PKM-001',
        wilayah: FacilityWilayahSummary(
          id: 'wil_1',
          name: 'Desa Sukamaju',
          code: '32.01.01.2001',
        ),
      ),
    ],
  );

  final testUserWithoutFacility = CurrentUser(
    id: 'user_2',
    email: 'unassigned@aldol.local',
    name: 'Bidan Baru',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: const [],
  );

  Widget createTestWidget({
    required Widget child,
    List<dynamic> overrides = const [],
    double width = 400,
    double height = 800,
  }) {
    return ForuiTestWrapper(
      overrides: overrides.cast(),
      child: MediaQuery(
        data: MediaQueryData(size: Size(width, height)),
        child: FScaffold(child: child),
      ),
    );
  }

  group('BarcodeScannerView & Manual Input', () {
    testWidgets('submits manual ID via lookup button', (tester) async {
      String? scannedId;

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: FScaffold(
            child: BarcodeScannerView(
              onBarcodeScanned: (id) => scannedId = id,
              enableCameraOnSupportedPlatforms: false,
            ),
          ),
        ),
      );

      final inputFinder = find.byKey(const Key('scanner_manual_input_field'));
      expect(inputFinder, findsOneWidget);

      await tester.enterText(inputFinder, 'IMN-2024-00042');
      await tester.pump();

      final buttonFinder = find.byKey(
        const Key('scanner_manual_submit_button'),
      );
      expect(tester.widget<FButton>(buttonFinder).onPress, isNotNull);

      await tester.tap(buttonFinder);
      await tester.pumpAndSettle();

      expect(scannedId, 'IMN-2024-00042');
    });

    testWidgets('submits manual ID via keyboard Enter submission', (
      tester,
    ) async {
      String? scannedId;

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: FScaffold(
            child: BarcodeScannerView(
              onBarcodeScanned: (id) => scannedId = id,
              enableCameraOnSupportedPlatforms: false,
            ),
          ),
        ),
      );

      final inputFinder = find.byKey(const Key('scanner_manual_input_field'));
      await tester.enterText(inputFinder, 'IMN-2024-00099');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();

      expect(scannedId, 'IMN-2024-00099');
    });

    testWidgets(
      'triggers scan event when custom camera scanner detects barcode',
      (tester) async {
        String? scannedId;

        await tester.pumpWidget(
          ForuiTestWrapper(
            child: FScaffold(
              child: BarcodeScannerView(
                onBarcodeScanned: (id) => scannedId = id,
                customCameraBuilder: (context, onScan) {
                  return FButton(
                    key: const Key('mock_camera_trigger_button'),
                    onPress: () => onScan('IMN-2024-CAMERA'),
                    child: const Text('Simulate Scan'),
                  );
                },
              ),
            ),
          ),
        );

        expect(
          find.byKey(const Key('mock_camera_trigger_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('mock_camera_trigger_button')));
        await tester.pumpAndSettle();

        expect(scannedId, 'IMN-2024-CAMERA');
      },
    );

    testWidgets(
      'shows in-progress feedback and disables submit while lookup is loading',
      (tester) async {
        var submitCount = 0;

        await tester.pumpWidget(
          ForuiTestWrapper(
            child: FScaffold(
              child: BarcodeScannerView(
                lookupState: const TriageLookupLoading('IMN-2024-00042'),
                onBarcodeScanned: (_) => submitCount++,
                customCameraBuilder: (context, onScan) => const SizedBox(),
              ),
            ),
          ),
        );

        final submitBtn = find.byKey(const Key('scanner_manual_submit_button'));
        expect(tester.widget<FButton>(submitBtn).onPress, isNull);
        expect(find.byType(FCircularProgress), findsWidgets);
        expect(
          find.byKey(const Key('scanner_status_feedback')),
          findsOneWidget,
        );
        expect(find.text('Searching for IMN-2024-00042…'), findsOneWidget);
        expect(find.text('Code captured · Looking up…'), findsOneWidget);

        await tester.tap(submitBtn);
        await tester.pump(const Duration(milliseconds: 200));
        expect(submitCount, 0);
      },
    );

    testWidgets('shows completion feedback for found, not-found, and error', (
      tester,
    ) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          child: FScaffold(
            child: BarcodeScannerView(
              lookupState: TriageLookupFound(testTriage),
              onBarcodeScanned: (_) {},
              enableCameraOnSupportedPlatforms: false,
            ),
          ),
        ),
      );

      expect(
        find.text('Scan & lookup complete · Aisyah Putri (IMN-2024-00042)'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: FScaffold(
            child: BarcodeScannerView(
              lookupState: const TriageLookupNotFound('IMN-MISSING-99'),
              onBarcodeScanned: (_) {},
              enableCameraOnSupportedPlatforms: false,
            ),
          ),
        ),
      );

      expect(
        find.text('Lookup complete · No record for IMN-MISSING-99'),
        findsOneWidget,
      );

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: FScaffold(
            child: BarcodeScannerView(
              lookupState: const TriageLookupError(message: 'Network error'),
              onBarcodeScanned: (_) {},
              enableCameraOnSupportedPlatforms: false,
            ),
          ),
        ),
      );

      expect(
        find.text('Lookup failed · Something went wrong. Please try again.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'closes camera when scan lookup completes for both success and failure',
      (tester) async {
        Widget buildScanner(TriageLookupState state) {
          return ForuiTestWrapper(
            child: FScaffold(
              child: BarcodeScannerView(
                lookupState: state,
                onBarcodeScanned: (_) {},
                customCameraBuilder: (context, onScan) =>
                    const SizedBox(key: Key('active_camera_viewfinder')),
              ),
            ),
          );
        }

        // 1. Loading -> Found closes camera
        await tester.pumpWidget(
          buildScanner(const TriageLookupLoading('IMN-2024-00042')),
        );
        expect(
          find.byKey(const Key('active_camera_viewfinder')),
          findsOneWidget,
        );

        await tester.pumpWidget(buildScanner(TriageLookupFound(testTriage)));
        expect(find.byKey(const Key('active_camera_viewfinder')), findsNothing);
        expect(find.text('Use Camera'), findsOneWidget);

        // 2. Re-open camera, then Loading -> NotFound closes camera
        await tester.tap(find.byKey(const Key('scanner_camera_toggle_button')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.byKey(const Key('active_camera_viewfinder')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          buildScanner(const TriageLookupLoading('IMN-MISSING-99')),
        );
        await tester.pumpWidget(
          buildScanner(const TriageLookupNotFound('IMN-MISSING-99')),
        );
        expect(find.byKey(const Key('active_camera_viewfinder')), findsNothing);

        // 3. Re-open camera, then Loading -> Error closes camera
        await tester.tap(find.byKey(const Key('scanner_camera_toggle_button')));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.byKey(const Key('active_camera_viewfinder')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          buildScanner(const TriageLookupLoading('IMN-ERR-01')),
        );
        await tester.pumpWidget(
          buildScanner(const TriageLookupError(message: 'Timeout')),
        );
        expect(find.byKey(const Key('active_camera_viewfinder')), findsNothing);
      },
    );
  });

  group('TriageSummaryCard rendering & actions', () {
    testWidgets(
      'renders all demographic, clinical warnings, immunization, growth, and wilayah data',
      (tester) async {
        await tester.pumpWidget(
          createTestWidget(
            child: SingleChildScrollView(
              child: TriageSummaryCard(triage: testTriage),
            ),
            overrides: [
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              sessionProvider.overrideWith(
                () => TestSessionNotifier(
                  SessionAuthenticated(testUserWithFacility),
                ),
              ),
            ],
          ),
        );

        // Demographics
        expect(find.text('Aisyah Putri'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);
        expect(find.text('Blood B'), findsOneWidget);
        expect(find.text('Female'), findsOneWidget);

        // Warnings: Contraindications & Disability
        expect(find.text('Clinical Contraindications'), findsOneWidget);
        expect(find.text('Disability / Special Care'), findsOneWidget);
        expect(find.textContaining('Severe egg allergy'), findsOneWidget);
        expect(find.textContaining('Cerebral Palsy'), findsOneWidget);

        // Immunization status & summary
        expect(find.text('Overdue'), findsOneWidget);
        expect(find.text('Immunization Series'), findsOneWidget);
        expect(find.text('5/10 series (50%)'), findsOneWidget);
        expect(find.textContaining('Polio 3 #3'), findsOneWidget);
        expect(find.textContaining('DPT-HB-Hib 3 #3'), findsOneWidget);

        // Latest growth
        expect(find.text('8.5 kg'), findsOneWidget);
        expect(find.text('72.0 cm'), findsOneWidget);
        expect(find.text('HC 44.0 cm'), findsOneWidget);

        // Wilayah & Guardians
        expect(find.text('Desa Sukamaju'), findsOneWidget);
        expect(find.textContaining('Siti Aminah (Mother)'), findsOneWidget);
        expect(find.text('081234567890'), findsOneWidget);

        // Recent visits
        expect(find.textContaining('Puskesmas Bogor Tengah'), findsOneWidget);
        expect(find.textContaining('BCG, Polio 1'), findsOneWidget);
      },
    );

    testWidgets('Record Visit button is disabled when staff has 0 facilities', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          child: SingleChildScrollView(
            child: TriageSummaryCard(triage: testTriage),
          ),
          overrides: [
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            sessionProvider.overrideWith(
              () => TestSessionNotifier(
                SessionAuthenticated(testUserWithoutFacility),
              ),
            ),
          ],
        ),
      );

      final recordVisitButton = find.byKey(
        const Key('triage_record_visit_button'),
      );
      expect(recordVisitButton, findsOneWidget);
      expect(tester.widget<FButton>(recordVisitButton).onPress, isNull);
    });

    testWidgets('Record Visit button is enabled when staff has >= 1 facility', (
      tester,
    ) async {
      await tester.pumpWidget(
        createTestWidget(
          child: SingleChildScrollView(
            child: TriageSummaryCard(triage: testTriage),
          ),
          overrides: [
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            sessionProvider.overrideWith(
              () => TestSessionNotifier(
                SessionAuthenticated(testUserWithFacility),
              ),
            ),
          ],
        ),
      );

      final recordVisitButton = find.byKey(
        const Key('triage_record_visit_button'),
      );
      expect(recordVisitButton, findsOneWidget);
      expect(tester.widget<FButton>(recordVisitButton).onPress, isNotNull);
    });
  });

  group('TriageNotFoundCard', () {
    testWidgets('renders 404 details with New Scan button', (tester) async {
      bool scanAgainTriggered = false;

      await tester.pumpWidget(
        createTestWidget(
          child: TriageNotFoundCard(
            medicalRecordId: 'IMN-MISSING-99',
            onScanAgain: () => scanAgainTriggered = true,
          ),
        ),
      );

      expect(find.text('Child Record Not Found'), findsOneWidget);
      expect(
        find.text('No child matched Medical Record ID IMN-MISSING-99.'),
        findsOneWidget,
      );

      final scanAgainBtn = find.byKey(
        const Key('triage_not_found_scan_again_button'),
      );
      expect(scanAgainBtn, findsOneWidget);
      await tester.tap(scanAgainBtn);
      await tester.pumpAndSettle();
      expect(scanAgainTriggered, isTrue);
    });
  });

  group('RecentChildrenQuickPick', () {
    testWidgets('tapping quick-pick item triggers selection callback', (
      tester,
    ) async {
      ChildListItem? selectedChild;

      await tester.pumpWidget(
        createTestWidget(
          child: RecentChildrenQuickPick(
            onSelectChild: (child) => selectedChild = child,
          ),
          overrides: [
            recentChildrenProvider.overrideWith(
              (ref) => Future.value(testRecentChildren),
            ),
          ],
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Recent Children'), findsOneWidget);
      expect(find.text('Aisyah Putri'), findsOneWidget);

      final childItemFinder = find.byKey(
        const Key('quick_pick_child_child_123'),
      );
      expect(childItemFinder, findsOneWidget);

      await tester.tap(childItemFinder);
      await tester.pumpAndSettle();

      expect(selectedChild, isNotNull);
      expect(selectedChild!.medicalRecordId, 'IMN-2024-00042');
    });
  });

  group('ScanScreen End-to-End & Responsive Layout', () {
    testWidgets('lookup flow: idle -> manual enter -> found triage card', (
      tester,
    ) async {
      final fakeRepo = FakeChildrenRepository(
        triageResult: testTriage,
        childrenList: testRecentChildren,
      );

      await tester.pumpWidget(
        createTestWidget(
          child: const ScanScreen(enableCameraOnSupportedPlatforms: false),
          overrides: [
            childrenRepositoryProvider.overrideWithValue(fakeRepo),
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            sessionProvider.overrideWith(
              () => TestSessionNotifier(
                SessionAuthenticated(testUserWithFacility),
              ),
            ),
          ],
          width: 400,
        ),
      );

      await tester.pumpAndSettle();

      // Starts in idle state
      expect(find.text('Ready for Triage'), findsOneWidget);

      // Enter ID in manual field
      final inputFinder = find.byKey(const Key('scanner_manual_input_field'));
      await tester.enterText(inputFinder, 'IMN-2024-00042');
      await tester.pump();

      // Tap Lookup
      final lookupBtn = find.byKey(const Key('scanner_manual_submit_button'));
      await tester.tap(lookupBtn);
      await tester.pumpAndSettle();

      // Displays triage summary
      expect(
        find.descendant(
          of: find.byType(TriageSummaryCard),
          matching: find.text('Aisyah Putri'),
        ),
        findsOneWidget,
      );
      expect(find.text('Blood B'), findsOneWidget);
      expect(
        find.text('Scan & lookup complete · Aisyah Putri (IMN-2024-00042)'),
        findsOneWidget,
      );

      // Compact layout order: scanner -> triage result -> recent children at bottom
      final scannerY = tester.getTopLeft(find.byType(BarcodeScannerView)).dy;
      final resultY = tester.getTopLeft(find.byType(TriageSummaryCard)).dy;
      final recentY = tester
          .getTopLeft(find.byType(RecentChildrenQuickPick))
          .dy;
      expect(scannerY, lessThan(resultY));
      expect(resultY, lessThan(recentY));
    });

    testWidgets(
      'not found lookup flow: displays 404 card and resets on Scan Again',
      (tester) async {
        final fakeRepo = FakeChildrenRepository(
          triageResult: null, // Returns null for not found
          childrenList: testRecentChildren,
        );

        await tester.pumpWidget(
          createTestWidget(
            child: const ScanScreen(enableCameraOnSupportedPlatforms: false),
            overrides: [
              childrenRepositoryProvider.overrideWithValue(fakeRepo),
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              sessionProvider.overrideWith(
                () => TestSessionNotifier(
                  SessionAuthenticated(testUserWithFacility),
                ),
              ),
            ],
            width: 400,
          ),
        );

        await tester.pumpAndSettle();

        // Enter missing ID
        final inputFinder = find.byKey(const Key('scanner_manual_input_field'));
        await tester.enterText(inputFinder, 'IMN-UNKNOWN-00');
        await tester.pump();

        await tester.tap(find.byKey(const Key('scanner_manual_submit_button')));
        await tester.pumpAndSettle();

        // Displays Not Found Card
        expect(find.text('Child Record Not Found'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(TriageNotFoundCard),
            matching: find.text(
              'No child matched Medical Record ID IMN-UNKNOWN-00.',
            ),
          ),
          findsOneWidget,
        );
        // Scroll and tap New Scan
        final scanAgainFinder = find.byKey(
          const Key('triage_not_found_scan_again_button'),
        );
        await tester.ensureVisible(scanAgainFinder);
        await tester.tap(scanAgainFinder);
        await tester.pumpAndSettle();

        // Resets back to idle
        expect(find.text('Ready for Triage'), findsOneWidget);
      },
    );

    testWidgets(
      'responsive layout at compact width (400px) and expanded width (1000px)',
      (tester) async {
        final fakeRepo = FakeChildrenRepository(
          triageResult: testTriage,
          childrenList: testRecentChildren,
        );

        // 1. Compact (400px)
        await tester.pumpWidget(
          createTestWidget(
            child: const ScanScreen(enableCameraOnSupportedPlatforms: false),
            overrides: [
              childrenRepositoryProvider.overrideWithValue(fakeRepo),
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              sessionProvider.overrideWith(
                () => TestSessionNotifier(
                  SessionAuthenticated(testUserWithFacility),
                ),
              ),
            ],
            width: 400,
            height: 800,
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(FHeader), findsNothing);
        expect(find.text('Barcode / QR Lookup'), findsOneWidget);

        // 2. Expanded / Desktop (1000px)
        await tester.pumpWidget(
          createTestWidget(
            child: const ScanScreen(enableCameraOnSupportedPlatforms: false),
            overrides: [
              childrenRepositoryProvider.overrideWithValue(fakeRepo),
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              sessionProvider.overrideWith(
                () => TestSessionNotifier(
                  SessionAuthenticated(testUserWithFacility),
                ),
              ),
            ],
            width: 1000,
            height: 800,
          ),
        );

        await tester.pumpAndSettle();
        expect(find.byType(FHeader), findsNothing);
        expect(find.text('Ready for Triage'), findsOneWidget);
      },
    );

    testWidgets('scanner action buttons meet 48x48 minimum touch target', (
      tester,
    ) async {
      final fakeRepo = FakeChildrenRepository(
        triageResult: testTriage,
        childrenList: testRecentChildren,
      );

      await tester.pumpWidget(
        createTestWidget(
          child: const ScanScreen(enableCameraOnSupportedPlatforms: false),
          overrides: [
            childrenRepositoryProvider.overrideWithValue(fakeRepo),
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            sessionProvider.overrideWith(
              () => TestSessionNotifier(
                SessionAuthenticated(testUserWithFacility),
              ),
            ),
          ],
          width: 400,
          height: 800,
        ),
      );
      await tester.pumpAndSettle();

      final inputFinder = find.byKey(const Key('scanner_manual_input_field'));
      final submitFinder = find.byKey(
        const Key('scanner_manual_submit_button'),
      );
      final cameraBtnFinder = find.byKey(
        const Key('scanner_camera_toggle_button'),
      );

      final inputRect = tester.getRect(inputFinder);
      final submitRect = tester.getRect(submitFinder);
      final cameraBtnRect = tester.getRect(cameraBtnFinder);

      // Input and search button share equal height.
      expect(submitRect.height, closeTo(inputRect.height, 0.5));

      // Camera button sits below the input/search row and spans its full width.
      expect(cameraBtnRect.top, greaterThanOrEqualTo(inputRect.bottom));
      expect(cameraBtnRect.left, closeTo(inputRect.left, 0.5));
      expect(cameraBtnRect.right, closeTo(submitRect.right, 0.5));

      final cameraBtnSize = cameraBtnRect.size;
      expect(cameraBtnSize.width, greaterThanOrEqualTo(48));
      expect(cameraBtnSize.height, greaterThanOrEqualTo(48));

      // Trigger a lookup so the "New Scan" reset button appears.
      await tester.enterText(
        find.byKey(const Key('scanner_manual_input_field')),
        'IMN-2024-00042',
      );
      await tester.tap(find.byKey(const Key('scanner_manual_submit_button')));
      await tester.pumpAndSettle();

      final resetBtnSize = tester.getSize(
        find.byKey(const Key('scan_screen_reset_appbar_button')),
      );
      expect(resetBtnSize.width, greaterThanOrEqualTo(48));
      expect(resetBtnSize.height, greaterThanOrEqualTo(48));
    });

    test('cameraErrorMessageForCode maps error codes to distinct messages', () {
      expect(
        cameraErrorMessageForCode(MobileScannerErrorCode.permissionDenied),
        contains('permission denied'),
      );
      expect(
        cameraErrorMessageForCode(MobileScannerErrorCode.unsupported),
        contains('unsupported'),
      );
      expect(
        cameraErrorMessageForCode(MobileScannerErrorCode.genericError),
        contains('failed to start'),
      );
    });
  });
}
