import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/scan/presentation/views/scan_screen.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_list_item.dart';
import 'package:my_app/shared/models/clinical_triage.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/models/paginated_children.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/repositories/children_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/forui_test_wrapper.dart';

class _TestSessionNotifier extends SessionNotifier {
  _TestSessionNotifier(this.initialState);
  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now();
  final testDob = DateTime(now.year - 1, now.month, now.day);
  final testGrowthDate = DateTime.utc(2026, 5, 10);
  final testVisitDate = DateTime.utc(2026, 5, 1);

  final testTriage = ClinicalTriage(
    id: 'child_123',
    name: 'Aisyah Putri',
    sex: ChildSex.female,
    dateOfBirth: testDob,
    medicalRecordId: 'IMN-2026-00042',
    active: true,
    bloodType: ChildBloodType.b,
    contraindications: 'Severe egg allergy',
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
        relationship: 'MOTHER',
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
          dueDate: DateTime(2025, 10, 15),
        ),
      ],
      dosesDueToday: [
        DoseStatusResult(
          vaccineId: 'v_dpt_3',
          vaccineName: 'DPT-HB-Hib 3',
          doseNumber: 3,
          status: DoseStatus.notYetDue,
          recommendedAgeMonths: 4,
          dueDate: DateTime(2026, 5, 1),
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
        medicalRecordId: 'IMN-2026-00042',
        dateOfBirth: testDob,
        sex: ChildSex.female,
        wilayah: const ChildWilayahSummary(
          id: 'wil_1',
          name: 'Desa Sukamaju',
          code: '32.01.01.2001',
          level: 'DESA',
        ),
        guardians: const [],
      ),
    ],
    total: 1,
    page: 1,
    pageSize: 5,
    totalPages: 1,
  );

  const testUser = CurrentUser(
    id: 'user_1',
    email: 'midwife@vaxly.id',
    name: 'Bidan Dewi',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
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

  Widget buildScanScreen({
    required Locale locale,
    required FakeChildrenRepository fakeChildrenRepo,
  }) {
    return ForuiTestWrapper(
      locale: locale,
      overrides: [
        tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        sessionProvider.overrideWith(
          () => _TestSessionNotifier(const SessionAuthenticated(testUser)),
        ),
        childrenRepositoryProvider.overrideWithValue(fakeChildrenRepo),
      ],
      child: const ScanScreen(enableCameraOnSupportedPlatforms: false),
    );
  }

  testWidgets('visible camera error follows a live language change', (
    tester,
  ) async {
    final repo = FakeChildrenRepository(childrenList: testRecentChildren);
    Future<void> showLocale(String code) async {
      await tester.pumpWidget(
        buildScanScreen(locale: Locale(code), fakeChildrenRepo: repo),
      );
      await tester.pumpAndSettle();
    }

    await showLocale('en');
    await tester.tap(find.text('Use Camera'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Camera unavailable'), findsOneWidget);

    await showLocale('id');
    expect(find.textContaining('Camera unavailable'), findsNothing);
    expect(find.textContaining('Kamera tidak tersedia'), findsOneWidget);
  });

  group('ScanScreen localization (en & id)', () {
    testWidgets(
      'renders idle, found, not-found, and error states in Indonesian',
      (tester) async {
        final repo = FakeChildrenRepository(
          childrenList: testRecentChildren,
          triageResult: testTriage,
        );

        await tester.pumpWidget(
          buildScanScreen(locale: const Locale('id'), fakeChildrenRepo: repo),
        );
        await tester.pumpAndSettle();

        // Idle UI copy in Bahasa Indonesia
        expect(find.text('Triase Klinis & Pindai'), findsOneWidget);
        expect(find.text('Pindai Barcode / QR'), findsOneWidget);
        expect(find.text('Gunakan Kamera'), findsOneWidget);
        expect(find.text('ID Rekam Medis atau URL KMS'), findsOneWidget);
        expect(find.text('Siap untuk Triase'), findsOneWidget);
        expect(find.text('Anak Terbaru'), findsOneWidget);

        // Clinical data remains untranslated
        expect(find.text('Aisyah Putri'), findsOneWidget);
        expect(find.text('IMN-2026-00042 · Desa Sukamaju'), findsOneWidget);

        // Tap quick pick to trigger Found state
        await tester.tap(find.byKey(const Key('quick_pick_child_child_123')));
        await tester.pumpAndSettle();

        // TriageSummaryCard in Bahasa Indonesia
        expect(find.text('Pindai Baru'), findsWidgets);
        expect(find.text('Perempuan'), findsOneWidget);
        expect(find.text('Terlambat'), findsOneWidget);
        expect(find.text('Kontraindikasi Klinis'), findsOneWidget);
        expect(find.text('Disabilitas / Perawatan Khusus'), findsOneWidget);
        expect(find.text('Rangkaian Imunisasi'), findsOneWidget);
        expect(find.text('Pertumbuhan Terbaru'), findsOneWidget);
        expect(find.text('Wali'), findsOneWidget);
        expect(find.text('Siti Aminah (Ibu)'), findsOneWidget);
        expect(find.text('Kunjungan Terbaru'), findsOneWidget);
        expect(find.text('Catat Kunjungan'), findsOneWidget);
        expect(find.text('Buka Catatan Lengkap'), findsOneWidget);

        // Growth measurements keep dot decimals and universal kg/cm units
        expect(find.text('8.5 kg'), findsOneWidget);
        expect(find.text('72.0 cm'), findsOneWidget);
        expect(find.text('LK 44.0 cm'), findsOneWidget);

        // Clinical / administrative data stays untranslated
        expect(find.text('Severe egg allergy'), findsOneWidget);
        expect(find.text('Cerebral Palsy'), findsOneWidget);
        expect(find.text('BCG, Polio 1'), findsOneWidget);

        // Trigger Not Found state
        repo.triageResult = null;
        await tester.enterText(
          find.byKey(const Key('scanner_manual_input_field')),
          'IMN-MISSING-1',
        );
        await tester.tap(find.byKey(const Key('scanner_manual_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Data Anak Tidak Ditemukan'), findsOneWidget);
        expect(
          find.text('Pencarian selesai · Tidak ada data untuk IMN-MISSING-1'),
          findsOneWidget,
        );

        // Trigger Error state — must use localizeError, never raw backend string
        repo.shouldFail = true;
        repo.failureException = const AppException(
          'RAW_BACKEND_ERROR_DO_NOT_SHOW',
          code: AppErrorCode.networkError,
        );
        await tester.enterText(
          find.byKey(const Key('scanner_manual_input_field')),
          'IMN-ERR-1',
        );
        await tester.tap(find.byKey(const Key('scanner_manual_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('RAW_BACKEND_ERROR_DO_NOT_SHOW'),
          findsNothing,
        );
        expect(
          find.text(
            'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
          ),
          findsOneWidget,
        );
        expect(find.text('Reset'), findsOneWidget);
      },
    );

    testWidgets('renders idle and found states in English', (tester) async {
      final repo = FakeChildrenRepository(
        childrenList: testRecentChildren,
        triageResult: testTriage,
      );

      await tester.pumpWidget(
        buildScanScreen(locale: const Locale('en'), fakeChildrenRepo: repo),
      );
      await tester.pumpAndSettle();

      expect(find.text('Clinical Triage & Scan'), findsOneWidget);
      expect(find.text('Barcode / QR Lookup'), findsOneWidget);
      expect(find.text('Use Camera'), findsOneWidget);
      expect(find.text('Ready for Triage'), findsOneWidget);
      expect(find.text('Recent Children'), findsOneWidget);

      await tester.tap(find.byKey(const Key('quick_pick_child_child_123')));
      await tester.pumpAndSettle();

      expect(find.text('Female'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('Clinical Contraindications'), findsOneWidget);
      expect(find.text('Siti Aminah (Mother)'), findsOneWidget);
      expect(find.text('8.5 kg'), findsOneWidget);
      expect(find.text('72.0 cm'), findsOneWidget);
      expect(find.text('HC 44.0 cm'), findsOneWidget);
      expect(find.text('Record Visit'), findsOneWidget);
      expect(find.text('Open Full Record'), findsOneWidget);
    });
  });
}
