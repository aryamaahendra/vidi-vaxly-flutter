import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/children/data/models/child_detail.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/children/data/models/child_list_item.dart';
import 'package:my_app/features/children/presentation/views/edit_child_screen.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/models/wilayah.dart';
import 'package:my_app/shared/providers/reference_providers.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/models/clinical_triage.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';
import 'package:my_app/shared/widgets/app_date_picker_field.dart';
import 'package:my_app/shared/widgets/app_segmented_control.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/fake_wilayah_repository.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testUser = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Nurlina',
    email: 'nurlina@puskesmas.go.id',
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

  final testChildDetail = ChildDetail(
    id: 'ch_edit_123',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    placeOfBirth: 'Bogor',
    disability: 'None',
    contraindicationNotes: 'Mild peanut allergy',
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    wilayah: const ChildWilayahSummary(
      id: 'wil_desa_kabobona',
      name: 'Kabobona',
      code: '72.10.12.2011',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      ChildGuardian(
        id: 'g_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
      ),
    ],
  );

  Widget createWidgetUnderTest({
    required FakeChildrenRepository fakeRepo,
    required FakeWilayahRepository fakeWilayahRepo,
    String childId = 'ch_edit_123',
  }) {
    final fakeTokenStorage = FakeTokenStorage();
    fakeTokenStorage.saveToken('test-token');
    final fakeAuthRepo = FakeAuthRepository(
      currentUser: testUser,
      tokenStorage: fakeTokenStorage,
    );

    final router = GoRouter(
      initialLocation: '/children/$childId/edit',
      routes: [
        GoRoute(
          path: '/children/:id/edit',
          builder: (context, state) =>
              EditChildScreen(childId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/children/:id',
          builder: (context, state) => FScaffold(
            child: Text('Child Detail Page: ${state.pathParameters['id']}'),
          ),
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(fakeTokenStorage),
        authRepositoryProvider.overrideWithValue(fakeAuthRepo),
        childrenRepositoryProvider.overrideWithValue(fakeRepo),
        wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: FLocalizations.localizationsDelegates,
        supportedLocales: FLocalizations.supportedLocales,
        builder: (context, child) => FTheme(
          data: FTheme.neutral.light.touch,
          child: FToaster(child: child!),
        ),
      ),
    );
  }

  testWidgets('Pre-fills child demographic data, MRID, and pre-fills Wilayah', (
    tester,
  ) async {
    final fakeRepo = FakeChildrenRepository(childDetail: testChildDetail);
    final fakeWilayahRepo = FakeWilayahRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeWilayahRepo: fakeWilayahRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Check pre-filled values
    expect(find.text('IMN-2024-00042'), findsOneWidget);
    expect(find.text('Muhammad Rizky'), findsOneWidget);
    expect(find.text('3201010101230001'), findsOneWidget);
    expect(find.text('Bogor'), findsOneWidget);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Mild peanut allergy'), findsOneWidget);
    expect(find.text('Jun 15, 2023'), findsOneWidget);

    // Check Domicile transfer warning text
    expect(
      find.text(
        'Updating Wilayah transfers the child\'s administrative domicile (Pindah Wilayah) across health jurisdictions.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Saves demographic edits and invokes updateChild', (
    tester,
  ) async {
    final fakeRepo = FakeChildrenRepository(childDetail: testChildDetail);
    final fakeWilayahRepo = FakeWilayahRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeWilayahRepo: fakeWilayahRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Edit name
    await tester.enterText(
      find.byKey(const Key('edit_child_full_name_field')),
      'Muhammad Rizky Pratama',
    );

    // Tap save
    await tester.ensureVisible(find.byKey(const Key('edit_child_save_button')));
    await tester.tap(find.byKey(const Key('edit_child_save_button')));
    await tester.pumpAndSettle();

    expect(fakeRepo.updateChildCallCount, 1);
  });

  testWidgets('Shows error state on load failure with retry button', (
    tester,
  ) async {
    final fakeRepo = FakeChildrenRepository(
      childDetail: testChildDetail,
      shouldFail: true,
    );
    final fakeWilayahRepo = FakeWilayahRepository();

    await tester.pumpWidget(
      createWidgetUnderTest(
        fakeRepo: fakeRepo,
        fakeWilayahRepo: fakeWilayahRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit_child_error')), findsOneWidget);
    expect(find.text('Failed to load child record'), findsOneWidget);

    // Fix failure and tap retry
    fakeRepo.shouldFail = false;
    await tester.tap(find.byKey(const Key('edit_child_retry_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('edit_child_error')), findsNothing);
    expect(find.text('Muhammad Rizky'), findsOneWidget);
  });

  testWidgets(
    'Opening Edit Child pre-fills all 4 Wilayah tiers using code and level (never UUID)',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(childDetail: testChildDetail);
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      for (final call in fakeWilayahRepo.recordedCalls) {
        expect(call.search, isNot('wil_desa_kabobona'));
        expect(call.pageSize, 1000);
      }
      final prefillCall = fakeWilayahRepo.recordedCalls.firstWhere(
        (c) => c.search != null,
      );
      expect(prefillCall.search, '72.10.12.2011');
      expect(prefillCall.level, WilayahLevel.desaKelurahan);

      final element = tester.element(find.byType(EditChildScreen));
      final container = ProviderScope.containerOf(element);
      final state = container.read(wilayahCascadeFamily('edit_child_domicile'));
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
      expect(state.isComplete, isTrue);
      expect(state.leafWilayahId, 'wil_desa_kabobona');
    },
  );

  testWidgets(
    'Submitting out-of-scope edit surfaces 403 clinical guidance banner and keeps form fields intact',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(childDetail: testChildDetail);
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Modify fields
      await tester.enterText(
        find.byKey(const Key('edit_child_full_name_field')),
        'Walk-in Child Edit',
      );
      await tester.ensureVisible(find.byKey(const Key('edit_child_pob_field')));
      await tester.enterText(
        find.byKey(const Key('edit_child_pob_field')),
        'Bandung',
      );

      // Configure 403 forbidden failure on submit
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        "You can only edit children registered in your facility's Wilayah or who have visited your facility. Record a visit first or ask an Admin.",
        code: AppErrorCode.forbidden,
        statusCode: 403,
        rawCode: 'FORBIDDEN',
      );

      // Tap save
      await tester.ensureVisible(
        find.byKey(const Key('edit_child_save_button')),
      );
      await tester.tap(find.byKey(const Key('edit_child_save_button')));
      await tester.pumpAndSettle();

      // Verify guidance banner is displayed
      expect(find.byKey(const Key('edit_child_error_banner')), findsOneWidget);
      expect(
        find.text(
          "You can only edit children registered in your facility's Wilayah or who have visited your facility. Record a visit first or ask an Admin.",
        ),
        findsOneWidget,
      );

      // Verify form fields remain intact
      expect(find.text('Walk-in Child Edit'), findsOneWidget);
      expect(find.text('Bandung'), findsOneWidget);
      expect(find.text('IMN-2024-00042'), findsOneWidget);
    },
  );

  testWidgets(
    'Duplicate child NIK 409 conflict shows dialog and resolves internal ID via triage lookup before navigating',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        childDetail: testChildDetail,
        triageResult: ClinicalTriage(
          id: 'ch_existing_conflicting_456',
          name: 'Existing Child',
          sex: ChildSex.male,
          dateOfBirth: DateTime(2023, 6, 15),
          medicalRecordId: 'IMN-2024-99999',
          active: true,
          wilayah: const ChildWilayahSummary(
            id: 'wil_kabobona',
            name: 'Kabobona',
          ),
          immunizationStatus: const TriageImmunizationStatus(
            childId: 'ch_existing_conflicting_456',
            childOverallStatus: ChildOverallStatus.upToDate,
            dosesCompleted: 0,
          ),
        ),
      );
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Modify NIK
      await tester.enterText(
        find.byKey(const Key('edit_child_nik_field')),
        '3201019999990001',
      );

      // Set 409 duplicate child conflict
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        'Child with this NIK already registered',
        code: AppErrorCode.conflict,
        statusCode: 409,
        details: {'medicalRecordId': 'IMN-2024-99999'},
      );

      // Submit
      await tester.ensureVisible(
        find.byKey(const Key('edit_child_save_button')),
      );
      await tester.tap(find.byKey(const Key('edit_child_save_button')));
      await tester.pumpAndSettle();

      // Duplicate NIK dialog appears
      expect(
        find.byKey(const Key('duplicate_child_nik_dialog')),
        findsOneWidget,
      );
      expect(
        find.text(
          'A child with this NIK already exists (Medical Record ID: IMN-2024-99999).',
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('open_existing_child_button')),
        findsOneWidget,
      );

      // Clear failure so lookupTriage succeeds
      fakeRepo.shouldFail = false;
      fakeRepo.failureException = null;

      // Tap Open Existing Child
      await tester.tap(find.byKey(const Key('open_existing_child_button')));
      await tester.pumpAndSettle();
      // Verify triage lookup called and navigated to internal ID
      expect(fakeRepo.lookupTriageCallCount, 1);
      expect(find.byKey(const Key('duplicate_child_nik_dialog')), findsNothing);
      expect(
        find.text('Child Detail Page: ch_existing_conflicting_456'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Duplicate child NIK 409 conflict keeps form fields and shows inline banner when triage lookup fails or is not found',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        childDetail: testChildDetail,
        triageResult: null, // lookup returns not found
      );
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Modify fields
      await tester.enterText(
        find.byKey(const Key('edit_child_full_name_field')),
        'Modified Name',
      );
      await tester.enterText(
        find.byKey(const Key('edit_child_nik_field')),
        '3201019999990001',
      );

      // Set 409 duplicate child conflict
      fakeRepo.shouldFail = true;
      fakeRepo.failureException = const AppException(
        'Child with this NIK already registered',
        code: AppErrorCode.conflict,
        statusCode: 409,
        details: {'medicalRecordId': 'IMN-2024-99999'},
      );

      // Submit
      await tester.ensureVisible(
        find.byKey(const Key('edit_child_save_button')),
      );
      await tester.tap(find.byKey(const Key('edit_child_save_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('duplicate_child_nik_dialog')),
        findsOneWidget,
      );

      // Tap Open Existing Child
      await tester.tap(find.byKey(const Key('open_existing_child_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.lookupTriageCallCount, 1);
      // Dialog closed, inline banner shown
      expect(find.byKey(const Key('duplicate_child_nik_dialog')), findsNothing);
      expect(find.byKey(const Key('edit_child_error_banner')), findsOneWidget);
      expect(find.textContaining('could not be opened'), findsOneWidget);
      // Form fields intact
      expect(find.text('Modified Name'), findsOneWidget);
      expect(find.text('3201019999990001'), findsOneWidget);
    },
  );

  testWidgets(
    'EditChildScreen uses Forui components and renders without overflow across widths',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(childDetail: testChildDetail);
      final fakeWilayahRepo = FakeWilayahRepository();

      for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          createWidgetUnderTest(
            fakeRepo: fakeRepo,
            fakeWilayahRepo: fakeWilayahRepo,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FScaffold), findsOneWidget);
        expect(find.text('Edit Child Details'), findsOneWidget);
        expect(find.byType(AppDatePickerField), findsOneWidget);
        expect(find.byType(AppSegmentedControl<ChildSex>), findsOneWidget);
        expect(find.byType(FButton), findsWidgets);
        expect(find.byType(TextFormField), findsNothing);
        expect(find.byType(SegmentedButton<ChildSex>), findsNothing);
        expect(tester.takeException(), isNull);
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );
}
