import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/features/children/data/models/child_registration_result.dart';
import 'package:my_app/features/children/presentation/views/register_child_screen.dart';
import 'package:my_app/shared/models/clinical_triage.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/reference_providers.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_list_item.dart';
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

  Widget createWidgetUnderTest({
    required FakeChildrenRepository fakeRepo,
    required FakeWilayahRepository fakeWilayahRepo,
    CurrentUser? currentUser,
  }) {
    final fakeTokenStorage = FakeTokenStorage();
    fakeTokenStorage.saveToken('test-token');
    final fakeAuthRepo = FakeAuthRepository(
      currentUser: currentUser ?? testUser,
      tokenStorage: fakeTokenStorage,
    );

    final router = GoRouter(
      initialLocation: '/register',
      routes: [
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterChildScreen(),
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
        currentUserProvider.overrideWithValue(currentUser ?? testUser),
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

  testWidgets(
    'Validation prevents submission when required fields are missing',
    (tester) async {
      final fakeRepo = FakeChildrenRepository();
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Submit immediately with blank form
      await tester.ensureVisible(
        find.byKey(const Key('register_child_submit_button')),
      );
      await tester.tap(find.byKey(const Key('register_child_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Child full name is required'), findsOneWidget);
      expect(fakeRepo.createChildCallCount, 0);
    },
  );

  testWidgets(
    'Guardian "Same Wilayah as Child" toggle hides and shows guardian Wilayah picker',
    (tester) async {
      final fakeRepo = FakeChildrenRepository();
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Default: same wilayah is checked -> no second picker
      expect(
        find.text('Guardian Domicile (4 Levels, Required) *'),
        findsNothing,
      );

      // Uncheck "Same Wilayah as Child"
      await tester.ensureVisible(
        find.byKey(const Key('same_wilayah_checkbox')),
      );
      await tester.tap(find.byKey(const Key('same_wilayah_checkbox')));
      await tester.pumpAndSettle();

      // Second picker appears
      expect(
        find.text('Guardian Domicile (4 Levels, Required) *'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('guardian_wilayah_picker_provinsi')),
        findsOneWidget,
      );

      // Check it again -> second picker hidden
      await tester.tap(find.byKey(const Key('same_wilayah_checkbox')));
      await tester.pumpAndSettle();

      expect(
        find.text('Guardian Domicile (4 Levels, Required) *'),
        findsNothing,
      );
    },
  );

  testWidgets(
    '409 Guardian Conflict displays dialog and resubmits with guardianProfileId',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        createResult: const ChildRegistrationGuardianConflict(
          guardianProfileId: 'guard_existing_123',
          message: 'Guardian NIK already exists',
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

      // Fill in required fields
      await tester.enterText(
        find.byKey(const Key('child_full_name_field')),
        'Bayi Sehat',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_full_name_field')),
        'Ibu Siti',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_nik_field')),
        '3201015505900001',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_phone_field')),
        '+628123456789',
      );

      // Pick Date of Birth (ignore upstream forui 0.28.0 GridCalendar Header Ahem-font overflow)
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains(
          'RenderFlex overflowed by 47 pixels',
        )) {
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
      // Pre-fill child wilayah (simulated by picker controller or cascading)
      final element = tester.element(find.byType(RegisterChildScreen));
      final container = ProviderScope.containerOf(element);
      await container
          .read(wilayahCascadeFamily('child_domicile').notifier)
          .prefillFromWilayah(FakeWilayahRepository.defaultDesa);
      await tester.pumpAndSettle();

      // Tap submit
      await tester.ensureVisible(
        find.byKey(const Key('register_child_submit_button')),
      );
      await tester.tap(find.byKey(const Key('register_child_submit_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.createChildCallCount, 1);
      expect(find.byKey(const Key('guardian_conflict_dialog')), findsOneWidget);
      expect(
        find.text(
          'A guardian with this NIK already exists. Do you want to link this child to the existing guardian?',
        ),
        findsOneWidget,
      );

      // Change repo response to success on subsequent call
      fakeRepo.createResult = ChildRegistrationSuccess(
        FakeChildrenRepository.defaultChildDetail,
      );

      // Tap Confirm Link to Existing Guardian
      await tester.tap(
        find.byKey(const Key('guardian_conflict_confirm_button')),
      );
      await tester.pumpAndSettle();

      expect(fakeRepo.createChildCallCount, 2);
    },
  );

  testWidgets(
    '409 Duplicate Child NIK conflict displays dialog with Open Existing Child CTA',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        createResult: const ChildRegistrationDuplicateNikConflict(
          medicalRecordId: 'IMN-2024-99999',
          message: 'Child NIK already exists',
        ),
        triageResult: ClinicalTriage(
          id: 'ch_lookup_999',
          name: 'Bayi Kembar',
          sex: ChildSex.male,
          dateOfBirth: DateTime(2023, 6, 15),
          medicalRecordId: 'IMN-2024-99999',
          active: true,
          wilayah: const ChildWilayahSummary(
            id: 'wil_kabobona',
            name: 'Kabobona',
          ),
          immunizationStatus: const TriageImmunizationStatus(
            childId: 'ch_lookup_999',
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

      // Fill in required fields
      await tester.enterText(
        find.byKey(const Key('child_full_name_field')),
        'Bayi Kembar',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_full_name_field')),
        'Ibu Siti',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_nik_field')),
        '3201015505900001',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_phone_field')),
        '+628123456789',
      );

      // Pick Date of Birth (ignore upstream forui 0.28.0 GridCalendar Header Ahem-font overflow)
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains(
          'RenderFlex overflowed by 47 pixels',
        )) {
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
      // Pre-fill child wilayah
      final element = tester.element(find.byType(RegisterChildScreen));
      final container = ProviderScope.containerOf(element);
      await container
          .read(wilayahCascadeFamily('child_domicile').notifier)
          .prefillFromWilayah(FakeWilayahRepository.defaultDesa);
      await tester.pumpAndSettle();

      // Tap submit
      await tester.ensureVisible(
        find.byKey(const Key('register_child_submit_button')),
      );
      await tester.tap(find.byKey(const Key('register_child_submit_button')));
      await tester.pumpAndSettle();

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

      // Tap Open Existing Child
      await tester.tap(find.byKey(const Key('open_existing_child_button')));
      await tester.pumpAndSettle();

      // Should lookup triage and navigate to internal child ID /children/ch_lookup_999
      expect(fakeRepo.lookupTriageCallCount, 1);
      expect(find.byKey(const Key('duplicate_child_nik_dialog')), findsNothing);
      expect(find.text('Child Detail Page: ch_lookup_999'), findsOneWidget);
    },
  );

  testWidgets(
    '409 Duplicate Child NIK conflict falls back to inline error banner when triage lookup fails or is not found',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        createResult: const ChildRegistrationDuplicateNikConflict(
          medicalRecordId: 'IMN-2024-99999',
          message: 'Child NIK already exists',
        ),
        triageResult: null, // returns null (not found)
      );
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Fill form
      await tester.enterText(
        find.byKey(const Key('child_full_name_field')),
        'Bayi Kembar',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_full_name_field')),
        'Ibu Siti',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_nik_field')),
        '3201015505900001',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_phone_field')),
        '+628123456789',
      );
      // Ignore upstream forui 0.28.0 GridCalendar Header Ahem-font overflow.
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains(
          'RenderFlex overflowed by 47 pixels',
        )) {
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
      final element = tester.element(find.byType(RegisterChildScreen));
      final container = ProviderScope.containerOf(element);
      await container
          .read(wilayahCascadeFamily('child_domicile').notifier)
          .prefillFromWilayah(FakeWilayahRepository.defaultDesa);
      await tester.pumpAndSettle();

      // Tap submit
      await tester.ensureVisible(
        find.byKey(const Key('register_child_submit_button')),
      );
      await tester.tap(find.byKey(const Key('register_child_submit_button')));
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
      expect(
        find.byKey(const Key('register_child_error_banner')),
        findsOneWidget,
      );
      expect(find.textContaining('could not be opened'), findsOneWidget);
      // Form inputs preserved
      expect(find.text('Bayi Kembar'), findsOneWidget);
      expect(find.text('Ibu Siti'), findsOneWidget);
      expect(find.text('3201015505900001'), findsOneWidget);
    },
  );

  testWidgets(
    'Successful registration displays success and invokes createChild',
    (tester) async {
      final fakeRepo = FakeChildrenRepository(
        createResult: ChildRegistrationSuccess(
          FakeChildrenRepository.defaultChildDetail,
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

      // Fill form
      await tester.enterText(
        find.byKey(const Key('child_full_name_field')),
        'Bayi Sukses',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_full_name_field')),
        'Ayah Budi',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_nik_field')),
        '3201011111900001',
      );
      await tester.enterText(
        find.byKey(const Key('guardian_phone_field')),
        '+628111222333',
      );

      // Pick Date of Birth (ignore upstream forui 0.28.0 GridCalendar Header Ahem-font overflow)
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains(
          'RenderFlex overflowed by 47 pixels',
        )) {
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
      // Pre-fill child wilayah
      final element = tester.element(find.byType(RegisterChildScreen));
      final container = ProviderScope.containerOf(element);
      await container
          .read(wilayahCascadeFamily('child_domicile').notifier)
          .prefillFromWilayah(FakeWilayahRepository.defaultDesa);
      await tester.pumpAndSettle();

      // Tap submit
      await tester.ensureVisible(
        find.byKey(const Key('register_child_submit_button')),
      );
      await tester.tap(find.byKey(const Key('register_child_submit_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.createChildCallCount, 1);
    },
  );

  testWidgets(
    'POSYANDU Staff opening Register Child pre-fills all 4 tiers via code search (never UUID)',
    (tester) async {
      const posyanduUser = CurrentUser(
        id: 'usr_staff_posyandu',
        name: 'Kader Posyandu',
        email: 'kader@posyandu.local',
        role: UserRole.staff,
        status: UserStatus.active,
        facilities: [
          AssignedFacility(
            id: 'fac_posyandu_1',
            name: 'Posyandu Melati',
            type: FacilityType.posyandu,
            wilayahId: 'wil_desa_kabobona',
            wilayah: FacilityWilayahSummary(
              id: 'wil_desa_kabobona',
              code: '72.10.12.2011',
              name: 'Kabobona',
              level: 'DESA_KELURAHAN',
            ),
            active: true,
          ),
        ],
      );

      final fakeRepo = FakeChildrenRepository();
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
          currentUser: posyanduUser,
        ),
      );
      await tester.pumpAndSettle();

      // Verify UUID was never sent as search query
      for (final call in fakeWilayahRepo.recordedCalls) {
        expect(call.search, isNot('wil_desa_kabobona'));
        expect(call.pageSize, 1000);
      }
      final prefillCall = fakeWilayahRepo.recordedCalls.firstWhere(
        (c) => c.search != null,
      );
      expect(prefillCall.search, '72.10.12.2011');

      // Verify all 4 tiers are prefilled
      final element = tester.element(find.byType(RegisterChildScreen));
      final container = ProviderScope.containerOf(element);
      final state = container.read(wilayahCascadeFamily('child_domicile'));
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
      expect(state.isComplete, isTrue);
      expect(state.leafWilayahId, 'wil_desa_kabobona');
    },
  );

  testWidgets(
    'PUSKESMAS Staff opening Register Child pre-fills 3 tiers with child desa options loaded and unselected',
    (tester) async {
      const puskesmasUser = CurrentUser(
        id: 'usr_staff_puskesmas',
        name: 'Staff Puskesmas',
        email: 'staff@puskesmas.local',
        role: UserRole.staff,
        status: UserStatus.active,
        facilities: [
          AssignedFacility(
            id: 'fac_puskesmas_1',
            name: 'Puskesmas Dolo',
            type: FacilityType.puskesmas,
            wilayahId: 'wil_kec_dolo',
            wilayah: FacilityWilayahSummary(
              id: 'wil_kec_dolo',
              code: '72.10.12',
              name: 'Kecamatan Dolo',
              level: 'KECAMATAN',
            ),
            active: true,
          ),
        ],
      );

      final fakeRepo = FakeChildrenRepository();
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        createWidgetUnderTest(
          fakeRepo: fakeRepo,
          fakeWilayahRepo: fakeWilayahRepo,
          currentUser: puskesmasUser,
        ),
      );
      await tester.pumpAndSettle();

      // Verify UUID was never sent as search query
      for (final call in fakeWilayahRepo.recordedCalls) {
        expect(call.search, isNot('wil_kec_dolo'));
        expect(call.pageSize, 1000);
      }

      // Verify no "Wilayah not found" error displayed
      expect(find.textContaining('not found'), findsNothing);

      final element = tester.element(find.byType(RegisterChildScreen));
      final container = ProviderScope.containerOf(element);
      final state = container.read(wilayahCascadeFamily('child_domicile'));
      expect(state.errorMessage, isNull);
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan, isNull);
      expect(state.isComplete, isFalse);
      expect(state.leafWilayahId, isNull);
      // Village options under Kecamatan Dolo are loaded
      expect(state.desaKelurahanList, isNotEmpty);
    },
  );

  testWidgets(
    'RegisterChildScreen uses Forui components and renders without overflow across widths',
    (tester) async {
      final fakeRepo = FakeChildrenRepository();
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
        expect(find.text('Register Child'), findsWidgets);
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
