import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/l10n/locale_provider.dart';
import 'package:my_app/features/profile/presentation/profile_page.dart';
import 'package:my_app/shared/models/user.dart';

import '../../../helpers/forui_test_wrapper.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const testUser = CurrentUser(
    id: 'user-1',
    name: 'Bidan Sari Kusuma',
    email: 'sari.kusuma@puskesmas.go.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac-1',
        name: 'Posyandu Melati Indah',
        code: 'PSY-01',
        type: FacilityType.posyandu,
        active: true,
        address: 'Jl. Kenanga No. 12',
        wilayah: FacilityWilayahSummary(
          id: 'wil-1',
          code: '3273010001',
          name: 'Kelurahan Sukamaju',
          level: 'VILLAGE',
        ),
      ),
    ],
  );

  testWidgets(
    'ProfilePage switches UI copy live via LanguageSwitcher while preserving user and facility data',
    (tester) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          overrides: [
            deviceLocaleProvider.overrideWithValue(const Locale('en')),
            currentUserProvider.overrideWithValue(testUser),
          ],
          child: const ProfilePage(),
        ),
      );
      await tester.pumpAndSettle();

      // Native switcher labels.
      expect(find.text('Bahasa Indonesia'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      // Initial English UI copy.
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Role'), findsOneWidget);
      expect(find.text('STAFF'), findsOneWidget);
      expect(find.text('Assigned Facilities'), findsOneWidget);
      expect(find.text('1 unit'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);

      // Clinical/user data.
      expect(find.text('Bidan Sari Kusuma'), findsOneWidget);
      expect(find.text('sari.kusuma@puskesmas.go.id'), findsOneWidget);
      expect(find.text('Posyandu Melati Indah'), findsOneWidget);
      expect(
        find.text('Kelurahan Sukamaju · Jl. Kenanga No. 12'),
        findsOneWidget,
      );

      // Tap Bahasa Indonesia.
      await tester.tap(find.text('Bahasa Indonesia'));
      await tester.pumpAndSettle();

      // UI copy updates immediately.
      expect(find.text('Bahasa'), findsOneWidget);
      expect(find.text('Peran'), findsOneWidget);
      expect(find.text('STAF'), findsOneWidget);
      expect(find.text('Fasilitas Ditugaskan'), findsOneWidget);
      expect(find.text('Aktif'), findsOneWidget);
      expect(find.text('Keluar'), findsOneWidget);

      // Native switcher labels remain unchanged.
      expect(find.text('Bahasa Indonesia'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);

      // User and Facility data remain completely untouched.
      expect(find.text('Bidan Sari Kusuma'), findsOneWidget);
      expect(find.text('sari.kusuma@puskesmas.go.id'), findsOneWidget);
      expect(find.text('Posyandu Melati Indah'), findsOneWidget);
      expect(
        find.text('Kelurahan Sukamaju · Jl. Kenanga No. 12'),
        findsOneWidget,
      );
    },
  );
}
