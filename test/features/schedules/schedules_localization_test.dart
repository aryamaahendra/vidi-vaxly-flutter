import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/schedules/presentation/views/schedule_detail_screen.dart';
import 'package:my_app/features/schedules/presentation/views/schedules_screen.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/posyandu_schedule.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/posyandu_schedules_repository.dart';

import '../../helpers/fake_facility_repository.dart';
import '../../helpers/fake_posyandu_schedules_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _LocalizedSchedulesSessionNotifier extends SessionNotifier {
  _LocalizedSchedulesSessionNotifier(this._user);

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

  final schedulesResponse = PaginatedPosyanduSchedules(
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
        staff: const [
          ScheduleStaff(id: 'st-1', name: 'Bidan Siti', email: 's@p.id'),
        ],
        eligibleChildrenCount: 10,
        servedChildrenCount: 4,
        totalSuggestedDoses: 8,
      ),
    ],
    total: 1,
    page: 1,
    pageSize: 15,
    totalPages: 1,
  );

  final detail = PosyanduScheduleDetail(
    id: 'sch-1',
    facilityId: 'fac-1',
    facilityName: 'Posyandu Melati',
    facilityCode: 'PSY-01',
    facilityAddress: 'Jl. Melati No. 5',
    wilayahName: 'Desa Sukamaju',
    scheduledDate: DateTime.utc(2026, 5, 15),
    startTime: '08:00',
    endTime: '11:00',
    status: PosyanduScheduleStatus.upcoming,
    staff: const [
      ScheduleStaff(id: 'st-1', name: 'Bidan Siti', email: 's@p.id'),
    ],
    eligibleChildrenCount: 10,
    servedChildrenCount: 4,
    totalSuggestedDoses: 8,
    staffConflicts: const [
      ScheduleStaffConflict(
        staffId: 'st-1',
        staffName: 'Bidan Siti',
        conflictingScheduleId: 'sch-2',
        conflictingFacilityName: 'Posyandu Anggrek',
        conflictingStartTime: '09:00',
        conflictingEndTime: '11:00',
      ),
    ],
    vaccineSummary: const [
      ScheduleVaccineSummary(
        vaccineId: 'v-1',
        vaccineName: 'BCG',
        totalSuggestedDoses: 5,
        pendingDoses: 3,
        administeredDoses: 2,
      ),
    ],
    eligibleChildren: [
      EligibleChild(
        id: 'ch-1',
        name: 'Alya Putri',
        medicalRecordId: 'MR-001',
        dateOfBirth: DateTime.utc(2025, 5, 15),
        gender: 'FEMALE',
        serviceStatus: EligibleChildServiceStatus.pending,
        guardianName: 'Ibu Dewi',
        guardianPhone: '08123456789',
        guardianRelationship: 'MOTHER',
        suggestedDoses: [
          SuggestedDose(
            vaccineId: 'v-1',
            vaccineName: 'BCG',
            urgency: 'due_on_date',
            administeredOnScheduleDate: false,
            dueDate: DateTime.utc(2026, 5, 15),
          ),
        ],
      ),
    ],
  );

  Widget buildList(Locale locale, {bool shouldFail = false}) {
    final repo = FakePosyanduSchedulesRepository(
      schedulesResponse: schedulesResponse,
      shouldFail: shouldFail,
      failureException: const AppException(
        'Raw schedule list error',
        code: AppErrorCode.networkError,
        rawCode: 'NETWORK_ERROR',
      ),
    );
    final facRepo = FakeFacilityRepository(
      facilitiesList: const PaginatedList(
        items: [
          Facility(
            id: 'fac-1',
            name: 'Posyandu Melati',
            type: FacilityType.posyandu,
            active: true,
          ),
        ],
        total: 1,
        page: 1,
        pageSize: 1000,
        totalPages: 1,
      ),
    );

    return MediaQuery(
      data: const MediaQueryData(size: Size(1200, 900)),
      child: ForuiTestWrapper(
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _LocalizedSchedulesSessionNotifier(staffUser),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(repo),
          facilityRepositoryProvider.overrideWithValue(facRepo),
        ],
        child: const SchedulesScreen(),
      ),
    );
  }

  Widget buildDetail(Locale locale, {bool shouldFail = false}) {
    final repo = FakePosyanduSchedulesRepository(
      shouldFail: shouldFail,
      failureException: const AppException(
        'Raw schedule detail error',
        code: AppErrorCode.notFound,
        rawCode: 'NOT_FOUND',
      ),
    )..scheduleDetailResponse = detail;

    return MediaQuery(
      data: const MediaQueryData(size: Size(1200, 900)),
      child: ForuiTestWrapper(
        locale: locale,
        overrides: [
          sessionProvider.overrideWith(
            () => _LocalizedSchedulesSessionNotifier(staffUser),
          ),
          posyanduSchedulesRepositoryProvider.overrideWithValue(repo),
        ],
        child: const ScheduleDetailScreen(scheduleId: 'sch-1'),
      ),
    );
  }

  group('SchedulesScreen localization (en & id)', () {
    testWidgets('renders English UI copy and preserves Posyandu & data', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildList(const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Posyandu Schedules'), findsOneWidget);
      expect(find.text('My Schedules'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Upcoming'), findsWidgets);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('All Facilities'), findsOneWidget);
      expect(find.text('Date & Time'), findsOneWidget);
      expect(find.text('Facility / Region'), findsOneWidget);
      expect(find.text('Assigned Staff'), findsOneWidget);
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('Doses'), findsOneWidget);
      expect(find.text('15 May 2026'), findsOneWidget);
      expect(find.text('Total: 1 schedule'), findsOneWidget);
      expect(find.text('Page 1 of 1'), findsOneWidget);

      // Untouched data
      expect(find.text('Posyandu Melati'), findsOneWidget);
      expect(find.text('Desa Sukamaju'), findsOneWidget);
      expect(find.text('Bidan Siti'), findsOneWidget);
    });

    testWidgets(
      'renders Bahasa Indonesia UI copy and keeps Posyandu proper noun',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildList(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Jadwal Posyandu'), findsOneWidget);
        expect(find.text('Jadwal Saya'), findsOneWidget);
        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('Hari Ini'), findsOneWidget);
        expect(find.text('Akan Datang'), findsWidgets);
        expect(find.text('Selesai'), findsOneWidget);
        expect(find.text('Semua Fasilitas'), findsOneWidget);
        expect(find.text('Tanggal & Waktu'), findsOneWidget);
        expect(find.text('Fasilitas / Wilayah'), findsOneWidget);
        expect(find.text('Staf Ditugaskan'), findsOneWidget);
        expect(find.text('Kehadiran'), findsOneWidget);
        expect(find.text('Dosis'), findsOneWidget);
        expect(find.text('15 Mei 2026'), findsOneWidget);
        expect(find.text('Total: 1 jadwal'), findsOneWidget);
        expect(find.text('Halaman 1 dari 1'), findsOneWidget);

        // Untouched data
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Desa Sukamaju'), findsOneWidget);
        expect(find.text('Bidan Siti'), findsOneWidget);
      },
    );

    testWidgets('renders localized error state via localizeError in id', (
      tester,
    ) async {
      await tester.pumpWidget(buildList(const Locale('id'), shouldFail: true));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Raw schedule list error'), findsNothing);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });

  group('ScheduleDetailScreen localization (en & id)', () {
    testWidgets('renders English UI copy and preserves clinical data', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildDetail(const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Posyandu Schedule Detail'), findsOneWidget);
      expect(find.text('Staff Scheduling Conflict Detected'), findsOneWidget);
      expect(
        find.text(
          'Bidan Siti is also assigned to Posyandu Anggrek (09:00 - 11:00)',
        ),
        findsOneWidget,
      );
      expect(find.text('Children Served'), findsOneWidget);
      expect(find.text('Total Doses'), findsOneWidget);
      expect(find.text('Cold-Chain Vaccine Preparation'), findsOneWidget);
      expect(find.text('Suggested: 5'), findsOneWidget);
      expect(find.text('Pending: 3'), findsOneWidget);
      expect(find.text('Done: 2'), findsOneWidget);
      expect(find.text('Eligible Children Roster'), findsOneWidget);
      expect(find.text('Child Name & ID'), findsOneWidget);
      expect(find.text('Suggested Doses'), findsOneWidget);
      expect(find.text('BCG • Due Today'), findsOneWidget);

      // Untouched data
      expect(find.text('Posyandu Melati'), findsOneWidget);
      expect(find.text('Alya Putri'), findsOneWidget);
      expect(find.text('Ibu Dewi'), findsOneWidget);
      expect(find.text('BCG'), findsOneWidget);
    });

    testWidgets(
      'renders Bahasa Indonesia UI copy and preserves clinical data',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildDetail(const Locale('id')));
        await tester.pumpAndSettle();

        expect(find.text('Detail Jadwal Posyandu'), findsOneWidget);
        expect(find.text('Konflik Jadwal Staf Terdeteksi'), findsOneWidget);
        expect(
          find.text(
            'Bidan Siti juga ditugaskan di Posyandu Anggrek (09:00 - 11:00)',
          ),
          findsOneWidget,
        );
        expect(find.text('Anak Terlayani'), findsOneWidget);
        expect(find.text('Total Dosis'), findsOneWidget);
        expect(find.text('Persiapan Vaksin Rantai Dingin'), findsOneWidget);
        expect(find.text('Disarankan: 5'), findsOneWidget);
        expect(find.text('Menunggu: 3'), findsOneWidget);
        expect(find.text('Selesai: 2'), findsOneWidget);
        expect(find.text('Daftar Anak Sasaran'), findsOneWidget);
        expect(find.text('Nama Anak & ID'), findsOneWidget);
        expect(find.text('Dosis Disarankan'), findsOneWidget);
        expect(find.text('BCG • Jatuh Tempo Hari Ini'), findsOneWidget);
        expect(find.text('15 Mei 2026'), findsOneWidget);

        // Untouched data
        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Alya Putri'), findsOneWidget);
        expect(find.text('Ibu Dewi'), findsOneWidget);
        expect(find.text('BCG'), findsOneWidget);
      },
    );

    testWidgets('renders localized error state via localizeError in id', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildDetail(const Locale('id'), shouldFail: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('Data yang diminta tidak ditemukan.'), findsOneWidget);
      expect(find.text('Raw schedule detail error'), findsNothing);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });
}
