import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/app.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'Verify no overflow errors when resizing window across widths from 320 to 2560',
    (tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_access_token': 'mock_access',
        'auth_refresh_token': 'mock_refresh',
      });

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

        await tester.pumpWidget(const ProviderScope(child: MyApp()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: 'Failed at width $w on Home page',
        );

        // Navigate to Profile using icon safely
        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Failed at width $w on Profile page',
        );

        // Navigate back to Home
        await tester.tap(find.byIcon(Icons.home_outlined));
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
      final widths = [320.0, 360.0, 480.0, 600.0, 750.0, 840.0, 1200.0, 1920.0];

      for (final w in widths) {
        // Height 500 simulates small phone with software keyboard active
        tester.view.physicalSize = Size(w, 500);
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(const ProviderScope(child: MyApp()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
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
