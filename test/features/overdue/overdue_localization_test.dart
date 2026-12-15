import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/overdue/presentation/views/overdue_screen.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';

import '../../helpers/fake_catalogs_repository.dart';
import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_overdue_repository.dart';
import '../../helpers/fake_wilayah_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _LocalizedOverdueSessionNotifier extends SessionNotifier {
  _LocalizedOverdueSessionNotifier(this._user);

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
      ),
    ],
  );

  final overdueResponse = OverdueListResponse(
    items: [
      OverdueChild(
        id: 'ov-1',
        name: 'Alya Putri',
        medicalRecordId: 'MR-001',
        facilityId: 'fac-1',
        facilityName: 'Posyandu Melati',
        wilayahId: 'wil-1',
        wilayahName: 'Desa Sukamaju',
        dateOfBirth: DateTime(2024, 5, 1),
        sex: ChildSex.female,
        daysOverdue: 20,
        guardians: const [
          OverdueGuardian(
            id: 'g-1',
            name: 'Ibu Dewi',
            phone: '08123456789',
            relationship: 'MOTHER',
          ),
        ],
        overdueDoses: [
          OverdueChildDose(
            vaccineName: 'Polio 2',
            doseNumber: 2,
            dueDate: DateTime.utc(2026, 4, 10),
          ),
        ],
      ),
    ],
    total: 1,
    page: 1,
    pageSize: 20,
    totalPages: 1,
    hasNextPage: false,
    hasPreviousPage: false,
  );

  Widget buildOverdue(
    Locale locale, {
    bool shouldFail = false,
    double width = 1000,
  }) {
    final fakeOverdueRepo = FakeOverdueRepository(
      overdueResponse: overdueResponse,
      shouldFail: shouldFail,
      failureException: const AppException(
        'Raw overdue backend error',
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
    final fakeCatalogsRepo = FakeCatalogsRepository();

    return MediaQuery(
      data: MediaQueryData(size: Size(width, 900)),
      child: ForuiTestWrapper(
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _LocalizedOverdueSessionNotifier(staffUser),
          ),
          overdueRepositoryProvider.overrideWithValue(fakeOverdueRepo),
          facilityRepositoryProvider.overrideWithValue(fakeFacilityRepo),
          catalogsRepositoryProvider.overrideWithValue(fakeCatalogsRepo),
          wilayahRepositoryProvider.overrideWithValue(FakeWilayahRepository()),
        ],
        child: const OverdueScreen(),
      ),
    );
  }

  group('OverdueScreen localization (en & id)', () {
    testWidgets(
      'renders English UI copy at expanded width and preserves data',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildOverdue(const Locale('en'), width: 1200));
        await tester.pumpAndSettle();

        expect(find.text('Overdue Outreach'), findsOneWidget);
        expect(find.text('1 Overdue'), findsOneWidget);
        expect(find.text('All'), findsOneWidget);
        expect(find.text('< 1 Mo'), findsOneWidget);
        expect(find.text('1–3 Mo'), findsOneWidget);
        expect(find.text('> 3 Mo'), findsOneWidget);
        expect(find.text('Child Name / MRID'), findsOneWidget);
        expect(find.text('Age / Sex'), findsOneWidget);
        expect(find.text('Region / Facility'), findsOneWidget);
        expect(find.text('Overdue Doses'), findsOneWidget);
        expect(find.text('Primary Guardian'), findsOneWidget);
        expect(find.text('Overdue'), findsOneWidget);
        expect(find.text('Action'), findsOneWidget);
        expect(find.text('Female'), findsOneWidget);
        expect(find.text('20d overdue'), findsOneWidget);
        expect(find.text('Record Visit'), findsOneWidget);

        // Clinical/admin data untouched
        expect(find.text('Alya Putri'), findsOneWidget);
        expect(find.text('Desa Sukamaju'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.textContaining('Ibu Dewi'), findsOneWidget);
        expect(find.textContaining('Polio 2'), findsOneWidget);
      },
    );

    testWidgets(
      'renders Bahasa Indonesia UI copy at expanded width and preserves data',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildOverdue(const Locale('id'), width: 1200));
        await tester.pumpAndSettle();

        expect(find.text('Penjangkauan Terlambat'), findsOneWidget);
        expect(find.text('1 Terlambat'), findsOneWidget);
        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('< 1 Bln'), findsOneWidget);
        expect(find.text('1–3 Bln'), findsOneWidget);
        expect(find.text('> 3 Bln'), findsOneWidget);
        expect(find.text('Nama Anak / No. RM'), findsOneWidget);
        expect(find.text('Usia / JK'), findsOneWidget);
        expect(find.text('Wilayah / Fasilitas'), findsOneWidget);
        expect(find.text('Dosis Terlambat'), findsOneWidget);
        expect(find.text('Wali Utama'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('Aksi'), findsOneWidget);
        expect(find.text('Perempuan'), findsOneWidget);
        expect(find.text('20h terlambat'), findsOneWidget);
        expect(find.text('Catat Kunjungan'), findsOneWidget);

        // Clinical/admin data untouched
        expect(find.text('Alya Putri'), findsOneWidget);
        expect(find.text('Desa Sukamaju'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.textContaining('Ibu Dewi'), findsOneWidget);
        expect(find.textContaining('Polio 2'), findsOneWidget);
      },
    );

    testWidgets('renders localized error state via localizeError in id', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildOverdue(const Locale('id'), shouldFail: true, width: 400),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat daftar terlambat'), findsOneWidget);
      expect(
        find.text('Terjadi kesalahan pada server. Silakan coba lagi nanti.'),
        findsOneWidget,
      );
      expect(find.text('Raw overdue backend error'), findsNothing);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });
}
