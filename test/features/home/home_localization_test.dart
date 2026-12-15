import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/home/data/models/dashboard_summary.dart';
import 'package:my_app/features/home/presentation/home_page.dart';
import 'package:my_app/features/home/presentation/providers/dashboard_providers.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_list_item.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/posyandu_schedules_repository.dart';

import '../../helpers/fake_posyandu_schedules_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _LocalizedHomeSessionNotifier extends SessionNotifier {
  _LocalizedHomeSessionNotifier(this._user);

  final CurrentUser _user;

  @override
  SessionState build() => SessionAuthenticated(_user);
}

class _FixedDashboardNotifier extends DashboardNotifier {
  _FixedDashboardNotifier(this._summary);

  final DashboardSummary _summary;

  @override
  Future<DashboardSummary> build() async => _summary;
}

class _ErrorDashboardNotifier extends DashboardNotifier {
  @override
  Future<DashboardSummary> build() async {
    throw const AppException(
      'Raw backend network failure',
      code: AppErrorCode.networkError,
      rawCode: 'NETWORK_ERROR',
    );
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const staffWithNoFacilities = CurrentUser(
    id: 'staff-1',
    name: 'Bidan Siti Rahma',
    email: 'siti@posyandu.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [],
  );

  final summary = DashboardSummary(
    totalChildren: 12,
    overdueCount: 2,
    assignedFacilityCount: 0,
    assignedFacilities: const [],
    topOverdueChildren: [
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
        daysOverdue: 15,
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
            dueDate: DateTime(2026, 4, 10),
          ),
        ],
      ),
    ],
    recentChildren: [
      ChildListItem(
        id: 'ch-1',
        name: 'Budi Santoso',
        medicalRecordId: 'MR-002',
        dateOfBirth: DateTime(2025, 1, 15),
        sex: ChildSex.male,
        wilayah: const ChildWilayahSummary(
          id: 'wil-1',
          code: '3273010001',
          name: 'Desa Sukamaju',
          level: 'DESA_KELURAHAN',
        ),
        guardians: const [],
      ),
    ],
  );

  final fakeSchedulesRepo = FakePosyanduSchedulesRepository(
    schedulesResponse: PaginatedPosyanduSchedules(
      items: [
        PosyanduScheduleListItem(
          id: 'sch-1',
          facilityId: 'fac-1',
          facilityName: 'Posyandu Melati',
          wilayahName: 'Desa Sukamaju',
          scheduledDate: DateTime.utc(2026, 5, 15),
          startTime: '08:00',
          endTime: '11:00',
          status: PosyanduScheduleStatus.upcoming,
          eligibleChildrenCount: 10,
          servedChildrenCount: 4,
          totalSuggestedDoses: 8,
        ),
      ],
      total: 1,
      page: 1,
      pageSize: 5,
      totalPages: 1,
    ),
  );

  Widget buildHome(Locale locale, {bool failDashboard = false}) {
    return ForuiTestWrapper(
      locale: locale,
      overrides: [
        sessionProvider.overrideWith(
          () => _LocalizedHomeSessionNotifier(staffWithNoFacilities),
        ),
        dashboardProvider.overrideWith(
          () => failDashboard
              ? _ErrorDashboardNotifier()
              : _FixedDashboardNotifier(summary),
        ),
        posyanduSchedulesRepositoryProvider.overrideWithValue(
          fakeSchedulesRepo,
        ),
      ],
      child: const HomePage(),
    );
  }

  group('HomePage localization (en & id)', () {
    testWidgets('renders English UI copy and preserves clinical data', (
      tester,
    ) async {
      await tester.pumpWidget(buildHome(const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Hi, Bidan Siti Rahma'), findsOneWidget);
      expect(find.text('Staff · No facility assigned'), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
      expect(find.text('Sync Now'), findsOneWidget);
      expect(find.text('Work Offline'), findsOneWidget);
      expect(find.text('No Assigned Facilities'), findsOneWidget);
      expect(find.text('Total Children'), findsOneWidget);
      expect(find.text('Overdue Children'), findsOneWidget);
      expect(find.text('Assigned Facilities'), findsOneWidget);
      expect(find.text('Scan KMS Card'), findsOneWidget);
      expect(find.text('Register Child'), findsOneWidget);
      expect(find.text('Posyandu Schedules'), findsOneWidget);
      expect(find.text('Upcoming Posyandu Schedules'), findsOneWidget);
      expect(find.text('Top Overdue Children'), findsOneWidget);
      expect(find.text('Recent Children'), findsOneWidget);
      expect(find.text('15 May 2026'), findsOneWidget);
      expect(find.text('10 eligible children • 8 doses'), findsOneWidget);

      // Clinical/admin data untouched
      expect(find.text('Posyandu Melati'), findsWidgets);
      expect(find.text('Alya Putri'), findsOneWidget);
      expect(find.text('Budi Santoso'), findsOneWidget);
      expect(find.textContaining('Desa Sukamaju'), findsWidgets);
      expect(find.textContaining('Polio 2'), findsWidgets);
    });

    testWidgets(
      'renders Bahasa Indonesia UI copy and preserves clinical data',
      (tester) async {
        await tester.pumpWidget(buildHome(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Hai, Bidan Siti Rahma'), findsOneWidget);
        expect(find.text('Staf · Belum ada fasilitas'), findsOneWidget);
        expect(find.text('Daring'), findsOneWidget);
        expect(find.text('Sinkronkan Sekarang'), findsOneWidget);
        expect(find.text('Kerja Luring'), findsOneWidget);
        expect(find.text('Belum Ada Fasilitas Ditugaskan'), findsOneWidget);
        expect(find.text('Total Anak'), findsOneWidget);
        expect(find.text('Anak Terlambat'), findsOneWidget);
        expect(find.text('Fasilitas Ditugaskan'), findsOneWidget);
        expect(find.text('Pindai Kartu KMS'), findsOneWidget);
        expect(find.text('Daftar Anak'), findsOneWidget);
        expect(find.text('Jadwal Posyandu'), findsOneWidget);
        expect(find.text('Jadwal Posyandu Akan Datang'), findsOneWidget);
        expect(find.text('Anak Terlambat Teratas'), findsOneWidget);
        expect(find.text('Anak Terbaru'), findsOneWidget);
        expect(find.text('15 Mei 2026'), findsOneWidget);
        expect(find.text('10 anak sasaran • 8 dosis'), findsOneWidget);

        // Clinical/admin data untouched
        expect(find.text('Posyandu Melati'), findsWidgets);
        expect(find.text('Alya Putri'), findsOneWidget);
        expect(find.text('Budi Santoso'), findsOneWidget);
        expect(find.textContaining('Desa Sukamaju'), findsWidgets);
        expect(find.textContaining('Polio 2'), findsWidgets);
      },
    );

    testWidgets('renders localized error state via localizeError in id', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildHome(const Locale('id'), failDashboard: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat dasbor lapangan'), findsOneWidget);
      expect(
        find.text(
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Raw backend network failure'), findsNothing);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });
}
