import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/features/children/data/models/child_detail.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_list_item.dart';
import 'package:aldol/features/children/data/models/paginated_children.dart';
import 'package:aldol/features/children/presentation/providers/children_providers.dart';
import 'package:aldol/features/children/presentation/views/children_screen.dart';
import 'package:aldol/features/children/presentation/views/edit_child_screen.dart';
import 'package:aldol/features/children/presentation/views/register_child_screen.dart';
import 'package:aldol/shared/models/facility.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/facility_repository.dart';
import 'package:aldol/shared/repositories/wilayah_repository.dart';

import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_wilayah_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _LocalizedChildrenSessionNotifier extends SessionNotifier {
  _LocalizedChildrenSessionNotifier(this._user);

  final CurrentUser _user;

  @override
  SessionState build() => SessionAuthenticated(_user);
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const staffUser = CurrentUser(
    id: 'staff-1',
    name: 'Bidan Siti',
    email: 'siti@posyandu.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac-1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
        wilayahId: 'wil-desa-1',
        active: true,
      ),
    ],
  );

  final rosterChild = ChildListItem(
    id: 'ch-1',
    name: 'Ahmad Dahlan',
    medicalRecordId: 'IMN-2024-00001',
    dateOfBirth: DateTime.utc(2024, 5, 1),
    sex: ChildSex.male,
    wilayah: const ChildWilayahSummary(
      id: 'wil-desa-1',
      name: 'Desa Sukamaju',
      code: '32.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      ChildGuardian(
        id: 'g-1',
        name: 'Ibu Fatimah',
        relationshipType: ChildRelationshipType.mother,
        phone: '+62812345678',
      ),
    ],
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'ch-1',
      childOverallStatus: 'up_to_date',
      seriesCompletion: SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 4,
      ),
    ),
    latestGrowthMeasurement: const ChildGrowthMeasurement(
      weightKg: 10.5,
      heightCm: 78.2,
    ),
    lastVisitDate: DateTime.utc(2026, 4, 10),
  );

  final provisionalChild = ChildListItem(
    id: 'ch-2',
    name: 'Siti Aminah',
    medicalRecordId: 'PROV-002',
    dateOfBirth: DateTime.utc(2025, 1, 15),
    sex: ChildSex.female,
    wilayah: const ChildWilayahSummary(id: 'wil-desa-1', name: 'Desa Sukamaju'),
    guardians: const [],
    isProvisional: true,
  );

  Widget buildRoster(
    Locale locale, {
    List<ChildListItem>? items,
    bool shouldFail = false,
    double width = 1100,
  }) {
    final childItems = items ?? [rosterChild, provisionalChild];
    final fakeRepo = FakeChildrenRepository(
      childrenList: PaginatedChildren(
        items: childItems,
        total: childItems.length,
        page: 1,
        pageSize: 20,
        totalPages: 1,
      ),
      shouldFail: shouldFail,
      failureException: const AppException(
        'Raw children backend error',
        code: AppErrorCode.internalError,
        rawCode: 'INTERNAL_ERROR',
      ),
    );
    final fakeFacilityRepo = FakeFacilityRepository(
      myFacilities: const [
        Facility(
          id: 'fac-1',
          name: 'Posyandu Melati',
          type: FacilityType.posyandu,
          active: true,
        ),
      ],
    );

    return MediaQuery(
      key: ValueKey(
        'roster_${locale.languageCode}_${shouldFail}_${items?.length}',
      ),
      data: MediaQueryData(size: Size(width, 900)),
      child: ForuiTestWrapper(
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _LocalizedChildrenSessionNotifier(staffUser),
          ),
          childrenRepositoryProvider.overrideWithValue(fakeRepo),
          facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
          wilayahRepositoryProvider.overrideWithValue(FakeWilayahRepository()),
        ],
        child: const ChildrenScreen(),
      ),
    );
  }

  group('Children roster localization', () {
    testWidgets('renders roster table and filters in English and Indonesian', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1100, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildRoster(const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Search name, NIK, or MRID...'), findsOneWidget);
      expect(find.text('Showing 2 of 2 children'), findsOneWidget);
      expect(find.text('Child Name / MRID'), findsOneWidget);
      expect(find.text('DOB / Age'), findsOneWidget);
      expect(find.text('Sex'), findsOneWidget);
      expect(find.text('Region'), findsOneWidget);
      expect(find.text('Primary Guardian'), findsOneWidget);
      expect(find.text('Growth / Visit'), findsOneWidget);
      expect(find.text('Provisional · Pending Sync'), findsOneWidget);
      expect(find.text('Ibu Fatimah (Mother)'), findsOneWidget);

      expect(find.text('Ahmad Dahlan'), findsOneWidget);
      expect(find.text('IMN-2024-00001'), findsOneWidget);
      expect(find.text('Desa Sukamaju'), findsNWidgets(2));
      expect(find.text('10.5 kg / 78.2 cm'), findsOneWidget);

      await tester.pumpWidget(buildRoster(const Locale('id')));
      await tester.pumpAndSettle();

      expect(find.text('Cari nama, NIK, atau MRID...'), findsOneWidget);
      expect(find.text('Menampilkan 2 dari 2 anak'), findsOneWidget);
      expect(find.text('Nama Anak / MRID'), findsOneWidget);
      expect(find.text('Tgl Lahir / Usia'), findsOneWidget);
      expect(find.text('Jenis Kelamin'), findsOneWidget);
      expect(find.text('Wilayah'), findsOneWidget);
      expect(find.text('Wali Utama'), findsOneWidget);
      expect(find.text('Pertumbuhan / Kunjungan'), findsOneWidget);
      expect(find.text('Sementara · Menunggu Sinkronisasi'), findsOneWidget);
      expect(find.text('Ibu Fatimah (Ibu)'), findsOneWidget);
      expect(find.text('Laki-laki'), findsOneWidget);
      expect(find.text('Perempuan'), findsOneWidget);

      expect(find.text('Ahmad Dahlan'), findsOneWidget);
      expect(find.text('IMN-2024-00001'), findsOneWidget);
      expect(find.text('10.5 kg / 78.2 cm'), findsOneWidget);
    });

    testWidgets(
      'renders empty and error states in active locale without raw error text',
      (tester) async {
        await tester.pumpWidget(
          buildRoster(const Locale('id'), items: const []),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tidak ada anak ditemukan'), findsOneWidget);
        expect(
          find.text('Sesuaikan filter aktif atau daftarkan anak baru.'),
          findsOneWidget,
        );
        expect(find.text('Daftar Anak'), findsOneWidget);

        await tester.pumpWidget(
          buildRoster(const Locale('id'), shouldFail: true),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gagal memuat daftar anak'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.textContaining('Raw children backend error'), findsNothing);
        expect(
          find.text('Terjadi kesalahan pada server. Silakan coba lagi nanti.'),
          findsOneWidget,
        );
      },
    );
  });

  group('RegisterChildScreen localization', () {
    Widget buildRegister(Locale locale) {
      return ForuiTestWrapper(
        key: ValueKey('register_${locale.languageCode}'),
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _LocalizedChildrenSessionNotifier(staffUser),
          ),
          childrenRepositoryProvider.overrideWithValue(
            FakeChildrenRepository(),
          ),
          wilayahRepositoryProvider.overrideWithValue(FakeWilayahRepository()),
        ],
        child: const RegisterChildScreen(),
      );
    }

    testWidgets(
      'renders form labels, options, Wilayah tiers, and validation errors in en and id',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildRegister(const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Register Child'), findsNWidgets(2));
        expect(find.text('Child Demographics'), findsOneWidget);
        expect(find.text('Full Name *'), findsOneWidget);
        expect(find.text('Date of Birth *'), findsOneWidget);
        expect(find.text('Sex *'), findsOneWidget);
        expect(find.text('Male'), findsOneWidget);
        expect(find.text('Female'), findsOneWidget);
        expect(find.text('Primary Guardian'), findsOneWidget);
        expect(find.text('Relationship'), findsOneWidget);
        expect(find.text('Child Domicile Region *'), findsOneWidget);

        final submitBtn = find.byKey(const Key('register_child_submit_button'));
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Child full name is required.'), findsOneWidget);
        expect(find.text('Guardian full name is required.'), findsOneWidget);
        expect(find.text('Guardian NIK is required.'), findsOneWidget);

        await tester.pumpWidget(buildRegister(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Daftar Anak'), findsNWidgets(2));
        expect(find.text('Demografi Anak'), findsOneWidget);
        expect(find.text('Nama Lengkap *'), findsOneWidget);
        expect(find.text('Tanggal Lahir *'), findsOneWidget);
        expect(find.text('Jenis Kelamin *'), findsOneWidget);
        expect(find.text('Laki-laki'), findsOneWidget);
        expect(find.text('Perempuan'), findsOneWidget);
        expect(find.text('Wali Utama'), findsOneWidget);
        expect(find.text('Hubungan'), findsOneWidget);
        expect(find.text('Wilayah Domisili Anak *'), findsOneWidget);

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Nama lengkap anak wajib diisi.'), findsOneWidget);
        expect(find.text('Nama lengkap wali wajib diisi.'), findsOneWidget);
        expect(find.text('NIK wali wajib diisi.'), findsOneWidget);
      },
    );
  });

  group('EditChildScreen localization', () {
    final editChild = ChildDetail(
      id: 'ch_edit_1',
      name: 'Muhammad Rizky',
      nik: '3201010101230001',
      dateOfBirth: DateTime.utc(2023, 6, 15),
      sex: ChildSex.male,
      bloodType: ChildBloodType.o,
      medicalRecordId: 'IMN-2024-00042',
      active: true,
      wilayah: const ChildWilayahSummary(
        id: 'wil_kabobona',
        name: 'Kabobona',
        code: '72.01.01.2001',
        level: 'DESA_KELURAHAN',
      ),
      guardians: const [],
      createdAt: DateTime.utc(2024, 1, 1),
      updatedAt: DateTime.utc(2024, 1, 1),
    );

    Widget buildEdit(Locale locale, {bool shouldFailLoad = false}) {
      return ForuiTestWrapper(
        key: ValueKey('edit_${locale.languageCode}_$shouldFailLoad'),
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _LocalizedChildrenSessionNotifier(staffUser),
          ),
          childrenRepositoryProvider.overrideWithValue(
            FakeChildrenRepository(
              childDetail: editChild,
              shouldFail: shouldFailLoad,
              failureException: const AppException(
                'Raw edit load error',
                code: AppErrorCode.forbidden,
                rawCode: 'FORBIDDEN',
              ),
            ),
          ),
          wilayahRepositoryProvider.overrideWithValue(FakeWilayahRepository()),
        ],
        child: const EditChildScreen(childId: 'ch_edit_1'),
      );
    }

    testWidgets(
      'renders EditChildScreen labels, sex options, Wilayah tiers, and localized error in en and id',
      (tester) async {
        tester.view.physicalSize = const Size(900, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildEdit(const Locale('en')));
        await tester.pumpAndSettle();

        expect(find.text('Edit Child Details'), findsOneWidget);
        expect(find.text('Child Demographics'), findsOneWidget);
        expect(find.text('Full Name *'), findsOneWidget);
        expect(find.text('Child Domicile Region *'), findsOneWidget);
        expect(find.text('Save Changes'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);

        await tester.pumpWidget(buildEdit(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Ubah Detail Anak'), findsOneWidget);
        expect(find.text('Demografi Anak'), findsOneWidget);
        expect(find.text('Nama Lengkap *'), findsOneWidget);
        expect(find.text('Wilayah Domisili Anak *'), findsOneWidget);
        expect(find.text('Simpan Perubahan'), findsOneWidget);
        expect(find.text('IMN-2024-00042'), findsOneWidget);

        await tester.pumpWidget(
          buildEdit(const Locale('id'), shouldFailLoad: true),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ubah Detail Anak'), findsOneWidget);
        expect(find.text('Anak Tidak Ditemukan'), findsNothing);
        expect(find.text('Gagal memuat data anak'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.textContaining('Raw edit load error'), findsNothing);
      },
    );
  });
}
