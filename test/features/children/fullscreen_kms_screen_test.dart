import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/children/data/models/child_detail.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_list_item.dart';
import 'package:aldol/features/children/presentation/providers/children_providers.dart';
import 'package:aldol/features/children/presentation/views/fullscreen_kms_screen.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_token_storage.dart';

class TestSessionNotifier extends SessionNotifier {
  TestSessionNotifier(this.initialState);

  final SessionState initialState;

  @override
  SessionState build() => initialState;
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testUser = CurrentUser(
    id: 'usr_staff_1',
    name: 'Bidan Nurlina',
    email: 'bidan@posyandu.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
        wilayahId: 'wil_kabobona',
        active: true,
      ),
    ],
  );

  final testChild = ChildDetail(
    id: 'ch_test_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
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
    placeOfBirth: 'Bogor',
    guardians: const [
      ChildGuardian(
        id: 'cg_test_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
        address: 'Jl. Melati No. 12',
      ),
    ],
  );

  testWidgets(
    'FullscreenKmsScreen renders high-contrast QR & barcode SVGs and copy action',
    (tester) async {
      final fakeChildrenRepo = FakeChildrenRepository(
        childDetail: testChild,
        barcodeSvg: '<svg width="200" height="60"><rect width="200" height="60"/></svg>',
        qrCodeSvg: '<svg width="200" height="200"><rect width="200" height="200"/></svg>',
      );

      String? clipboardData;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (
            methodCall,
          ) async {
            if (methodCall.method == 'Clipboard.setData') {
              final args = methodCall.arguments as Map<dynamic, dynamic>;
              clipboardData = args['text'] as String?;
              return null;
            }
            return null;
          });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => TestSessionNotifier(const SessionAuthenticated(testUser)),
            ),
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            childrenRepositoryProvider.overrideWithValue(fakeChildrenRepo),
          ],
          child: MaterialApp(
            home: FTheme(
              data: AppTheme.buildForui(ColorThemeId.sage),
              child: const FToaster(
                child: FullscreenKmsScreen(childId: 'ch_test_1'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('fullscreen_kms_back_button')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('fullscreen_child_name')), findsOneWidget);
      expect(find.text('Muhammad Rizky'), findsOneWidget);
      expect(find.byKey(const Key('fullscreen_child_mrid')), findsOneWidget);
      expect(find.text('IMN-2024-00042'), findsOneWidget);

      expect(find.byKey(const Key('fullscreen_qr_svg')), findsOneWidget);
      expect(find.byKey(const Key('fullscreen_barcode_svg')), findsOneWidget);

      // Tap copy MRID button
      await tester.tap(find.byKey(const Key('fullscreen_copy_mrid')));
      await tester.pumpAndSettle();

      expect(clipboardData, equals('IMN-2024-00042'));
      expect(
        find.text('Copied Medical Record ID to clipboard'),
        findsOneWidget,
      );
      // Wait out the 2-second toast auto-dismiss timer cleanly.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'FullscreenKmsScreen shows per-code error and retry when SVG fails',
    (tester) async {
      final fakeRepo = _PerCodeFakeChildrenRepository(
        childDetail: testChild,
        failQr: true,
        failBarcode: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => TestSessionNotifier(const SessionAuthenticated(testUser)),
            ),
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            childrenRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            home: FTheme(
              data: AppTheme.buildForui(ColorThemeId.obsidian),
              child: const FToaster(
                child: FullscreenKmsScreen(childId: 'ch_test_1'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load QR code.'), findsOneWidget);
      expect(find.text('Could not load barcode.'), findsOneWidget);
      expect(
        find.byKey(const Key('fullscreen_qr_retry_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('fullscreen_barcode_retry_button')),
        findsOneWidget,
      );

      // Recover QR only, verify barcode stays in error state.
      fakeRepo.failQr = false;
      await tester.tap(find.byKey(const Key('fullscreen_qr_retry_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('fullscreen_qr_svg')), findsOneWidget);
      expect(find.text('Could not load barcode.'), findsOneWidget);
    },
  );

  testWidgets(
    'FullscreenKmsScreen wraps long MRID without overflow at 320px / 200% text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final longMridChild = ChildDetail(
        id: testChild.id,
        name: testChild.name,
        dateOfBirth: testChild.dateOfBirth,
        sex: testChild.sex,
        medicalRecordId: 'IMN-2026-VERY-LONG-RECORD-ID-99887766',
        active: testChild.active,
        wilayah: testChild.wilayah,
        guardians: testChild.guardians,
        createdAt: testChild.createdAt,
        updatedAt: testChild.updatedAt,
      );
      final fakeRepo = FakeChildrenRepository(
        childDetail: longMridChild,
        barcodeSvg: '<svg width="200" height="60"><rect width="200" height="60"/></svg>',
        qrCodeSvg: '<svg width="200" height="200"><rect width="200" height="200"/></svg>',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => TestSessionNotifier(const SessionAuthenticated(testUser)),
            ),
            tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
            childrenRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 700),
                textScaler: TextScaler.linear(2.0),
              ),
              child: FTheme(
                data: AppTheme.buildForui(ColorThemeId.sage),
                child: const FToaster(
                  child: FullscreenKmsScreen(childId: 'ch_test_1'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.text('IMN-2026-VERY-LONG-RECORD-ID-99887766'),
        findsOneWidget,
      );
    },
  );
}

class _PerCodeFakeChildrenRepository extends FakeChildrenRepository {
  _PerCodeFakeChildrenRepository({
    required super.childDetail,
    this.failQr = false,
    this.failBarcode = false,
  }) : super(
         barcodeSvg: '<svg width="200" height="60"><rect width="200" height="60"/></svg>',
         qrCodeSvg: '<svg width="200" height="200"><rect width="200" height="200"/></svg>',
       );

  bool failQr;
  bool failBarcode;

  @override
  Future<String> getCardQrCodeSvg(String id) async {
    if (failQr) {
      throw const AppException(
        'QR unavailable',
        code: AppErrorCode.networkError,
      );
    }
    return super.getCardQrCodeSvg(id);
  }

  @override
  Future<String> getCardBarcodeSvg(String id) async {
    if (failBarcode) {
      throw const AppException(
        'Barcode unavailable',
        code: AppErrorCode.networkError,
      );
    }
    return super.getCardBarcodeSvg(id);
  }
}
