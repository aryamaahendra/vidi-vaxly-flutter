import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/app.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_locale_storage.dart';
import 'helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget createTestApp({
    required FakeTokenStorage tokenStorage,
    required FakeAuthRepository authRepository,
  }) {
    return ProviderScope(
      overrides: [
        fakeLocaleStorageOverride,
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(authRepository),
      ],
      child: const MyApp(),
    );
  }

  testWidgets(
    'Verify no overflow errors when resizing window across widths from 320 to 2560',
    (tester) async {
      final tokenStorage = FakeTokenStorage(
        accessToken: 'mock_access',
        refreshToken: 'mock_refresh',
      );
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      final widths = [
        320.0,
        360.0,
        480.0,
        600.0,
        750.0,
        840.0,
        1024.0,
        1200.0,
        1440.0,
        1920.0,
        2560.0,
      ];

      for (final w in widths) {
        tester.view.physicalSize = Size(w, 900);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          createTestApp(
            tokenStorage: tokenStorage,
            authRepository: authRepository,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'Failed at width $w on Home page',
        );

        // Navigate to Profile using icon safely
        await tester.tap(find.byIcon(RemixIcons.user_3_line));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Failed at width $w on Profile page',
        );

        // Navigate back to Home
        await tester.tap(find.byIcon(RemixIcons.home_4_line));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Failed at width $w navigating back to Home',
        );

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    },
  );

  testWidgets(
    'Verify no overflow errors on LoginPage across widths from 320 to 2560 with keyboard open',
    (tester) async {
      final tokenStorage = FakeTokenStorage();
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      final widths = [320.0, 360.0, 480.0, 600.0, 750.0, 840.0, 1200.0, 1920.0];

      for (final w in widths) {
        // Height 500 simulates small phone with software keyboard active
        tester.view.physicalSize = Size(w, 500);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          createTestApp(
            tokenStorage: tokenStorage,
            authRepository: authRepository,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'Login page overflowed at width $w',
        );

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    },
  );
}
