import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/children/data/models/child_detail.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/children/data/models/child_list_item.dart';
import 'package:my_app/features/children/presentation/providers/children_providers.dart';
import 'package:my_app/features/children/presentation/views/fullscreen_kms_screen.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/repositories/children_repository.dart';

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
      await tester.pump();

      expect(clipboardData, equals('IMN-2024-00042'));
      expect(
        find.text('Copied Medical Record ID to clipboard'),
        findsOneWidget,
      );
    },
  );
}
