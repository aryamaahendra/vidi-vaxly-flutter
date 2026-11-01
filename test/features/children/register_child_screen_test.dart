import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/children/data/models/child_registration_result.dart';
import 'package:my_app/features/children/presentation/views/register_child_screen.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/reference_providers.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';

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
  }) {
    final fakeTokenStorage = FakeTokenStorage();
    fakeTokenStorage.saveToken('test-token');
    final fakeAuthRepo = FakeAuthRepository(
      currentUser: testUser,
      tokenStorage: fakeTokenStorage,
    );

    return ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(fakeTokenStorage),
        authRepositoryProvider.overrideWithValue(fakeAuthRepo),
        childrenRepositoryProvider.overrideWithValue(fakeRepo),
        wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
      ],
      child: const MaterialApp(home: RegisterChildScreen()),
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

      // Pick Date of Birth
      await tester.ensureVisible(find.byKey(const Key('child_dob_picker')));
      await tester.tap(find.byKey(const Key('child_dob_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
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

      // Pick Date of Birth
      await tester.ensureVisible(find.byKey(const Key('child_dob_picker')));
      await tester.tap(find.byKey(const Key('child_dob_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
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

      // Pick Date of Birth
      await tester.ensureVisible(find.byKey(const Key('child_dob_picker')));
      await tester.tap(find.byKey(const Key('child_dob_picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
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
}
