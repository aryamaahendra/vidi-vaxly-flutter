import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/children/data/models/child_guardian_input.dart';
import 'package:my_app/features/children/data/models/child_list_item.dart';
import 'package:my_app/features/children/data/models/child_registration_result.dart';
import 'package:my_app/features/children/data/models/clinical_triage.dart';
import 'package:my_app/features/children/data/models/create_child_request.dart';
import 'package:my_app/features/children/data/models/update_child_request.dart';
import 'package:my_app/features/children/presentation/providers/children_providers.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/user.dart';

import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_token_storage.dart';

void main() {
  late ProviderContainer container;
  late FakeChildrenRepository fakeRepository;
  late FakeTokenStorage fakeTokenStorage;
  late AppDatabase db;

  const mockUser = CurrentUser(
    id: 'usr_test_1',
    name: 'Bidan Nurlina',
    email: 'nurlina@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [],
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    fakeRepository = FakeChildrenRepository();
    fakeTokenStorage = FakeTokenStorage();
    await fakeTokenStorage.saveToken('test_token');

    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        tokenStorageProvider.overrideWithValue(fakeTokenStorage),
        childrenRepositoryProvider.overrideWithValue(fakeRepository),
      ],
    );

    await container.read(sessionProvider.notifier).initFuture;
    container.read(sessionProvider.notifier).setAuthenticated(mockUser);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('ChildrenFilterNotifier', () {
    test('resets page to 1 on search and filter changes', () {
      final notifier = container.read(childrenFilterProvider.notifier);

      notifier.setPage(3);
      expect(container.read(childrenFilterProvider).page, 3);

      notifier.setSearch('test');
      expect(container.read(childrenFilterProvider).page, 1);
      expect(container.read(childrenFilterProvider).search, 'test');

      notifier.setPage(5);
      notifier.setSex(ChildSex.female);
      expect(container.read(childrenFilterProvider).page, 1);
      expect(container.read(childrenFilterProvider).sex, ChildSex.female);

      notifier.setPage(4);
      notifier.setWilayahId('wil_1');
      expect(container.read(childrenFilterProvider).page, 1);
      expect(container.read(childrenFilterProvider).wilayahId, 'wil_1');

      notifier.setPage(2);
      notifier.setImmunizationStatus(ChildOverallStatus.overdue);
      expect(container.read(childrenFilterProvider).page, 1);
      expect(
        container.read(childrenFilterProvider).immunizationStatus,
        ChildOverallStatus.overdue,
      );

      notifier.reset();
      expect(
        container.read(childrenFilterProvider),
        const ChildrenFilterState(),
      );
    });
  });

  group('Children Roster Provider', () {
    test('fetches children from repository based on filter', () async {
      final roster = await container.read(childrenRosterProvider.future);
      expect(roster.items.length, 1);
      expect(fakeRepository.getChildrenCallCount, 1);
    });

    test('throws StateError when unauthenticated', () async {
      final unauthStorage = FakeTokenStorage();
      final unauthContainer = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(unauthStorage),
          childrenRepositoryProvider.overrideWithValue(fakeRepository),
        ],
      );
      addTearDown(unauthContainer.dispose);
      await unauthContainer.read(sessionProvider.notifier).initFuture;

      expect(
        () => unauthContainer.read(childrenRosterProvider.future),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('Child Detail Provider', () {
    test('loads detail by child id', () async {
      final detail = await container.read(
        childDetailProvider('ch_test_1').future,
      );
      expect(detail.id, 'ch_test_1');
      expect(fakeRepository.getChildCallCount, 1);
    });
  });

  group('KMS Card SVG Providers', () {
    test('fetches barcode SVG', () async {
      fakeRepository.barcodeSvg = '<svg>barcode_ok</svg>';
      final svg = await container.read(
        childBarcodeSvgProvider('ch_test_1').future,
      );
      expect(svg, '<svg>barcode_ok</svg>');
      expect(fakeRepository.getBarcodeCallCount, 1);
    });

    test('fetches QR code SVG', () async {
      fakeRepository.qrCodeSvg = '<svg>qrcode_ok</svg>';
      final svg = await container.read(
        childQrCodeSvgProvider('ch_test_1').future,
      );
      expect(svg, '<svg>qrcode_ok</svg>');
      expect(fakeRepository.getQrCodeCallCount, 1);
    });
  });

  group('TriageLookupNotifier', () {
    test('transitions: idle -> loading -> found', () async {
      fakeRepository.triageResult = ClinicalTriage(
        id: 'ch_test_1',
        name: 'Muhammad Rizky',
        sex: ChildSex.male,
        dateOfBirth: DateTime(2023, 6, 15),
        medicalRecordId: 'IMN-2024-00042',
        active: true,
        wilayah: const ChildWilayahSummary(id: 'wil_1', name: 'Kabobona'),
        immunizationStatus: const TriageImmunizationStatus(
          childId: 'ch_test_1',
          childOverallStatus: ChildOverallStatus.upToDate,
          dosesCompleted: 3,
        ),
      );

      final notifier = container.read(triageLookupProvider.notifier);
      expect(container.read(triageLookupProvider), isA<TriageLookupIdle>());

      final future = notifier.lookup(' imn-2024-00042 ');
      expect(container.read(triageLookupProvider), isA<TriageLookupLoading>());

      await future;
      final state = container.read(triageLookupProvider);
      expect(state, isA<TriageLookupFound>());
      final found = state as TriageLookupFound;
      expect(found.triage.medicalRecordId, 'IMN-2024-00042');
      expect(fakeRepository.lookupTriageCallCount, 1);
    });

    test('transitions to notFound when record missing', () async {
      fakeRepository.triageResult = null;

      final notifier = container.read(triageLookupProvider.notifier);
      await notifier.lookup('IMN-MISSING');

      final state = container.read(triageLookupProvider);
      expect(state, isA<TriageLookupNotFound>());
      final notFound = state as TriageLookupNotFound;
      expect(notFound.medicalRecordId, 'IMN-MISSING');
    });

    test('handles errors cleanly', () async {
      fakeRepository.shouldFail = true;
      fakeRepository.failureException = const AppException(
        'Network glitch',
        code: AppErrorCode.networkError,
      );

      final notifier = container.read(triageLookupProvider.notifier);
      await notifier.lookup('IMN-FAIL');

      final state = container.read(triageLookupProvider);
      expect(state, isA<TriageLookupError>());
      final error = state as TriageLookupError;
      expect(error.message, contains('Network glitch'));
    });

    test('reset restores idle state', () async {
      final notifier = container.read(triageLookupProvider.notifier);
      await notifier.lookup('IMN-TEST');
      expect(
        container.read(triageLookupProvider),
        isNot(isA<TriageLookupIdle>()),
      );

      notifier.reset();
      expect(container.read(triageLookupProvider), isA<TriageLookupIdle>());
    });
  });

  group('ChildActionsController', () {
    test('registerChild invalidates roster on success', () async {
      final controller = container.read(childActionsControllerProvider);

      // Pre-warm roster
      await container.read(childrenRosterProvider.future);
      expect(fakeRepository.getChildrenCallCount, 1);

      final result = await controller.registerChild(
        CreateChildRequest(
          name: 'Bayi',
          dateOfBirth: DateTime.now(),
          sex: ChildSex.male,
          wilayahId: 'wil_1',
          guardian: const ChildGuardianInput(
            relationshipType: ChildRelationshipType.mother,
          ),
        ),
      );

      expect(result, isA<ChildRegistrationSuccess>());

      // Fetch roster again - should trigger new call due to invalidation
      await container.read(childrenRosterProvider.future);
      expect(fakeRepository.getChildrenCallCount, 2);
    });

    test('updateChild invalidates detail and roster', () async {
      final controller = container.read(childActionsControllerProvider);

      // Pre-warm detail
      await container.read(childDetailProvider('ch_test_1').future);
      expect(fakeRepository.getChildCallCount, 1);

      final updated = await controller.updateChild(
        'ch_test_1',
        const UpdateChildRequest(name: 'Updated'),
      );
      expect(updated.name, 'Updated');

      // Fetch detail again - triggers new call due to invalidation
      await container.read(childDetailProvider('ch_test_1').future);
      expect(fakeRepository.getChildCallCount, 2);
    });
  });
}
