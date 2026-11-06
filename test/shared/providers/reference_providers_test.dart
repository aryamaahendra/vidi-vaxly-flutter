import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/wilayah.dart';
import 'package:my_app/shared/providers/reference_providers.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';

import '../../helpers/fake_catalogs_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_immunization_status_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/fake_wilayah_repository.dart';

void main() {
  const testStaffUser = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Nurlina',
    email: 'nurlina@vaxly.local',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [],
  );

  group('catalogsProvider', () {
    test('fetches once and caches during authenticated session', () async {
      final fakeCatalogsRepo = FakeCatalogsRepository();
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
          catalogsRepositoryProvider.overrideWithValue(fakeCatalogsRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).initFuture;
      container.read(sessionProvider.notifier).setAuthenticated(testStaffUser);
      // First read: triggers repository call
      final catalogs1 = await container.read(catalogsProvider.future);
      expect(catalogs1.vaccines.length, 1);
      expect(fakeCatalogsRepo.getCatalogsCallCount, 1);

      // Second read: cached in memory, call count remains 1
      final catalogs2 = await container.read(catalogsProvider.future);
      expect(identical(catalogs1, catalogs2), isTrue);
      expect(fakeCatalogsRepo.getCatalogsCallCount, 1);
    });

    test('invalidates on user logout', () async {
      final fakeCatalogsRepo = FakeCatalogsRepository();
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
          catalogsRepositoryProvider.overrideWithValue(fakeCatalogsRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).initFuture;
      container.read(sessionProvider.notifier).setAuthenticated(testStaffUser);
      await container.read(catalogsProvider.future);
      expect(fakeCatalogsRepo.getCatalogsCallCount, 1);

      // Sign out
      container.read(sessionProvider.notifier).setUnauthenticated();

      // Read now fails because session is unauthenticated
      expect(
        () => container.read(catalogsProvider.future),
        throwsA(isA<StateError>()),
      );
    });

    test('surfaces errors immediately without automatic retry', () async {
      final fakeCatalogsRepo = FakeCatalogsRepository(
        shouldFail: true,
        failureException: const AppException(
          'Network timeout',
          code: AppErrorCode.networkError,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
          catalogsRepositoryProvider.overrideWithValue(fakeCatalogsRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).initFuture;
      container.read(sessionProvider.notifier).setAuthenticated(testStaffUser);

      expect(
        () => container.read(catalogsProvider.future),
        throwsA(
          isA<AppException>().having(
            (e) => e.message,
            'message',
            'Network timeout',
          ),
        ),
      );
      // Auto-retry is disabled, so only 1 attempt
      expect(fakeCatalogsRepo.getCatalogsCallCount, 1);
    });

    test('vaccinesProvider returns paginated vaccines', () async {
      final fakeCatalogsRepo = FakeCatalogsRepository();
      final container = ProviderContainer(
        overrides: [
          catalogsRepositoryProvider.overrideWithValue(fakeCatalogsRepo),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        vaccinesProvider(const VaccineListQuery(search: 'BCG')).future,
      );
      expect(result.items.length, 1);
      expect(result.items.first.name, 'Polio (bOPV)');
      expect(fakeCatalogsRepo.getVaccinesCallCount, 1);
    });

    test('reactionTypesProvider returns paginated reaction types', () async {
      final fakeCatalogsRepo = FakeCatalogsRepository();
      final container = ProviderContainer(
        overrides: [
          catalogsRepositoryProvider.overrideWithValue(fakeCatalogsRepo),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        reactionTypesProvider(const ReactionTypeListQuery(search: 'Fever'))
            .future,
      );
      expect(result.items.length, 1);
      expect(result.items.first.name, 'Demam Ringan');
      expect(fakeCatalogsRepo.getReactionTypesCallCount, 1);
    });
  });

  group('facilityProviders', () {
    test('myFacilitiesProvider returns worker facilities', () async {
      final fakeFacilityRepo = FakeFacilityRepository();
      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
          facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(sessionProvider.notifier).initFuture;
      container.read(sessionProvider.notifier).setAuthenticated(testStaffUser);

      final myFacs = await container.read(myFacilitiesProvider.future);
      expect(myFacs.length, 1);
      expect(myFacs.first.name, 'Posyandu Melati');
    });

    test('facilitiesProvider queries with filter params', () async {
      final fakeFacilityRepo = FakeFacilityRepository();
      final container = ProviderContainer(
        overrides: [
          facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(
        facilitiesProvider(const FacilityListQuery(search: 'Melati')).future,
      );
      expect(result.items.first.name, 'Posyandu Melati');
      expect(fakeFacilityRepo.getFacilitiesCallCount, 1);
    });

    test('posyanduFacilitiesProvider queries POSYANDU type with pageSize 1000, filters active only, and sorts alphabetically', () async {
      final fakeFacilityRepo = FakeFacilityRepository(
        facilitiesList: PaginatedList<Facility>(
          items: const [
            Facility(
              id: 'fac_z',
              name: 'Posyandu Zebra',
              type: FacilityType.posyandu,
              address: 'Jl. Z',
              code: 'POS-003',
              wilayahId: 'wil_1',
              active: true,
            ),
            Facility(
              id: 'fac_a',
              name: 'Posyandu Anggrek',
              type: FacilityType.posyandu,
              address: 'Jl. A',
              code: 'POS-001',
              wilayahId: 'wil_1',
              active: true,
            ),
            Facility(
              id: 'fac_m',
              name: 'Posyandu Melati',
              type: FacilityType.posyandu,
              address: 'Jl. M',
              code: 'POS-002',
              wilayahId: 'wil_1',
              active: true,
            ),
            Facility(
              id: 'fac_inactive',
              name: 'Posyandu Inactive',
              type: FacilityType.posyandu,
              address: 'Jl. Inactive',
              code: 'POS-004',
              wilayahId: 'wil_1',
              active: false,
            ),
          ],
          total: 4,
          page: 1,
          pageSize: 1000,
          totalPages: 1,
        ),
      );
      final container = ProviderContainer(
        overrides: [
          facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
        ],
      );
      addTearDown(container.dispose);

      final result = await container.read(posyanduFacilitiesProvider.future);

      expect(fakeFacilityRepo.getFacilitiesCallCount, 1);
      final call = fakeFacilityRepo.recordedCalls.first;
      expect(call.type, FacilityType.posyandu);
      expect(call.pageSize, 1000);
      expect(result.map((f) => f.name).toList(), [
        'Posyandu Anggrek',
        'Posyandu Melati',
        'Posyandu Zebra',
      ]);
    });
  });

  group('WilayahCascadeController', () {
    test(
      'loads provinsi list and cascades down 4 levels, clearing children',
      () async {
        final fakeWilayahRepo = FakeWilayahRepository();
        final container = ProviderContainer(
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(wilayahCascadeProvider.notifier);

        // Wait for initial load
        await controller.loadProvinsiList();
        var state = container.read(wilayahCascadeProvider);
        expect(state.provinsiList.length, 1);
        expect(state.provinsiList.first.name, 'SULAWESI TENGAH');

        // Select Provinsi -> loads Kabupaten
        await controller.selectProvinsi(state.provinsiList.first);
        state = container.read(wilayahCascadeProvider);
        expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
        expect(state.kabupatenKotaList.length, 1);
        expect(state.kabupatenKotaList.first.name, 'KABUPATEN SIGI');

        // Select Kabupaten -> loads Kecamatan
        await controller.selectKabupatenKota(state.kabupatenKotaList.first);
        state = container.read(wilayahCascadeProvider);
        expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
        expect(state.kecamatanList.length, 1);
        expect(state.kecamatanList.first.name, 'KECAMATAN DOLO');

        // Select Kecamatan -> loads Desa
        await controller.selectKecamatan(state.kecamatanList.first);
        state = container.read(wilayahCascadeProvider);
        expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
        expect(state.desaKelurahanList.length, 1);
        expect(state.desaKelurahanList.first.name, 'KABOBONA');

        // Select Desa (leaf level)
        controller.selectDesaKelurahan(state.desaKelurahanList.first);
        state = container.read(wilayahCascadeProvider);
        expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
        expect(state.isComplete, isTrue);
        expect(state.leafWilayahId, 'wil_desa_kabobona');

        // Re-selecting Provinsi clears subordinate selections and lists
        await controller.selectProvinsi(state.provinsiList.first);
        state = container.read(wilayahCascadeProvider);
        expect(state.selectedKabupatenKota, isNull);
        expect(state.selectedKecamatan, isNull);
        expect(state.selectedDesaKelurahan, isNull);
        expect(state.isComplete, isFalse);
      },
    );

    test(
      'prefillFromWilayah parses ancestor chain and populates all 4 levels',
      () async {
        final fakeWilayahRepo = FakeWilayahRepository();
        final container = ProviderContainer(
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
          ],
        );
        addTearDown(container.dispose);

        final controller = container.read(wilayahCascadeProvider.notifier);

        // Pre-fill from target Desa with ancestor chain
        await controller.prefillFromWilayah(FakeWilayahRepository.defaultDesa);

        final state = container.read(wilayahCascadeProvider);
        expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
        expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
        expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
        expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
        expect(state.isComplete, isTrue);
        expect(state.leafWilayahId, 'wil_desa_kabobona');
      },
    );

    test('prefillFromWilayahId queries DESA_KELURAHAN level with search and resolves chain', () async {
      final fakeWilayahRepo = FakeWilayahRepository();
      final container = ProviderContainer(
        overrides: [
          wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(wilayahCascadeProvider.notifier);
      await controller.prefillFromWilayahId('wil_desa_kabobona');

      final state = container.read(wilayahCascadeProvider);
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
      expect(state.isComplete, isTrue);
      expect(state.leafWilayahId, 'wil_desa_kabobona');
    });

    test('prefillFromWilayahId with searchName searches by name and resolves chain', () async {
      final fakeWilayahRepo = FakeWilayahRepository();
      final container = ProviderContainer(
        overrides: [
          wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(wilayahCascadeProvider.notifier);
      await controller.prefillFromWilayahId(
        'wil_desa_kabobona',
        searchName: 'KABOBONA',
      );

      final state = container.read(wilayahCascadeProvider);
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
      expect(state.isComplete, isTrue);
      expect(state.leafWilayahId, 'wil_desa_kabobona');
    });

    test(
      'cascade tier fetches and prefill queries use pageSize: 1000',
      () async {
        final fakeWilayahRepo = FakeWilayahRepository();
        final container = ProviderContainer(
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
          ],
        );
        addTearDown(container.dispose);
        container.listen(wilayahCascadeProvider, (_, _) {});

        final controller = container.read(wilayahCascadeProvider.notifier);

        await controller.selectProvinsi(FakeWilayahRepository.defaultProvinsi);
        await controller.selectKabupatenKota(
          FakeWilayahRepository.defaultKabupaten,
        );
        await controller.selectKecamatan(
          FakeWilayahRepository.defaultKecamatan,
        );

        for (final call in fakeWilayahRepo.recordedCalls) {
          expect(call.pageSize, 1000);
        }
      },
    );

    test('prefillFromWilayahId queries with searchCode (never UUID) and level, requesting pageSize: 1000', () async {
      final fakeWilayahRepo = FakeWilayahRepository();
      final container = ProviderContainer(
        overrides: [
          wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
        ],
      );
      addTearDown(container.dispose);
      container.listen(wilayahCascadeProvider, (_, _) {});

      final controller = container.read(wilayahCascadeProvider.notifier);
      await controller.prefillFromWilayahId(
        'wil_desa_kabobona',
        searchCode: '72.10.12.2011',
        searchName: 'KABOBONA',
        level: WilayahLevel.desaKelurahan,
      );

      // Ensure none of the calls sent the UUID as search
      for (final call in fakeWilayahRepo.recordedCalls) {
        expect(call.search, isNot('wil_desa_kabobona'));
        expect(call.pageSize, 1000);
      }
      final firstPrefillCall = fakeWilayahRepo.recordedCalls.firstWhere(
        (c) => c.search != null,
      );
      expect(firstPrefillCall.search, '72.10.12.2011');
      expect(firstPrefillCall.level, WilayahLevel.desaKelurahan);

      final state = container.read(wilayahCascadeProvider);
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan?.name, 'KABOBONA');
      expect(state.isComplete, isTrue);
      expect(state.leafWilayahId, 'wil_desa_kabobona');
    });

    test('prefillFromWilayahId for PUSKESMAS (KECAMATAN) pre-fills 3 tiers and loads desa options with null selection', () async {
      final fakeWilayahRepo = FakeWilayahRepository();
      final container = ProviderContainer(
        overrides: [
          wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
        ],
      );
      addTearDown(container.dispose);
      container.listen(wilayahCascadeProvider, (_, _) {});

      final controller = container.read(wilayahCascadeProvider.notifier);
      await controller.prefillFromWilayahId(
        'wil_kec_dolo',
        searchCode: '72.10.12',
        searchName: 'KECAMATAN DOLO',
        level: WilayahLevel.kecamatan,
      );

      final state = container.read(wilayahCascadeProvider);
      expect(state.errorMessage, isNull);
      expect(state.selectedProvinsi?.name, 'SULAWESI TENGAH');
      expect(state.selectedKabupatenKota?.name, 'KABUPATEN SIGI');
      expect(state.selectedKecamatan?.name, 'KECAMATAN DOLO');
      expect(state.selectedDesaKelurahan, isNull);
      expect(state.isComplete, isFalse);
      expect(state.leafWilayahId, isNull);
      // Village options under Kecamatan Dolo must be loaded
      expect(state.desaKelurahanList, isNotEmpty);
      expect(
        state.desaKelurahanList.any((d) => d.id == 'wil_desa_kabobona'),
        isTrue,
      );
    });
  });

  group('immunizationStatusProvider', () {
    test(
      'calculates status with optional asOf timestamp and disabled auto-retry',
      () async {
        final fakeStatusRepo = FakeImmunizationStatusRepository();
        final container = ProviderContainer(
          overrides: [
            immunizationStatusRepositoryProvider.overrideWithValue(
              fakeStatusRepo,
            ),
          ],
        );
        addTearDown(container.dispose);

        final asOfDate = DateTime(2026, 3, 1);
        final query = ImmunizationStatusQuery(
          childId: 'ch_test_123',
          asOf: asOfDate,
        );

        final status = await container.read(
          immunizationStatusProvider(query).future,
        );
        expect(status.childId, 'ch_test_001');
        expect(fakeStatusRepo.lastChildId, 'ch_test_123');
        expect(fakeStatusRepo.lastAsOf, asOfDate);
        expect(fakeStatusRepo.getStatusCallCount, 1);
      },
    );
  });
}
