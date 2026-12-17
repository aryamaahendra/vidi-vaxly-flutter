import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/app.dart';
import 'package:my_app/core/config/app_config.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/shared/models/auth_models.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';

import '../helpers/fake_locale_storage.dart';
import '../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Mock Auth Flow Verification', () {
    test(
      'AppConfig.useMockAuth defaults to false in standard test environment',
      () {
        expect(AppConfig.useMockAuth, isFalse);
      },
    );

    test('MockAuthRepository allows sign in with seeded credentials and rejects invalid password', () async {
      final tokenStorage = FakeTokenStorage();
      final mockRepo = MockAuthRepository(tokenStorage: tokenStorage);

      // Valid Staff
      final res = await mockRepo.login(
        email: 'kader.melati@vidi-vaxly.local',
        password: 'password123',
      );
      expect(res.user.email, 'kader.melati@vidi-vaxly.local');
      expect(res.user.role, UserRole.staff);
      expect(res.user.facilities, isNotEmpty);
      expect(await tokenStorage.hasToken(), isTrue);

      // Valid Admin
      final adminRes = await mockRepo.login(
        email: 'super@admin.com',
        password: 'password123',
      );
      expect(adminRes.user.email, 'super@admin.com');
      expect(adminRes.user.role, UserRole.admin);

      // Invalid Password
      expect(
        () => mockRepo.login(
          email: 'kader.melati@vidi-vaxly.local',
          password: 'wrong_password',
        ),
        throwsException,
      );
    });

    testWidgets(
      'Simulated Mock Auth environment logs in kader.melati and transitions into authenticated app',
      (tester) async {
        tester.view.physicalSize = const Size(1000, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tokenStorage = FakeTokenStorage();
        final mockAuthRepo = MockAuthRepository(tokenStorage: tokenStorage);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(mockAuthRepo),
              // Use mock repositories that simulate USE_MOCK_AUTH=true behavior
              childrenRepositoryProvider.overrideWithValue(
                MockChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                MockOverdueRepository(),
              ),
              facilityRepositoryProvider.overrideWithValue(
                MockFacilityRepository(),
              ),
              catalogsRepositoryProvider.overrideWithValue(
                MockCatalogsRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Should be at /login
        expect(find.text('Sign In'), findsOneWidget);

        // 2. Fill login form with Kader Melati credentials
        final emailFinder = find.byType(FTextFormField).first;
        final passwordFinder = find.byType(FTextFormField).at(1);

        await tester.enterText(emailFinder, 'kader.melati@vidi-vaxly.local');
        await tester.enterText(passwordFinder, 'password123');
        await tester.pump();

        // 3. Tap Sign In
        final submitButton = find.widgetWithText(FButton, 'Sign In');
        expect(submitButton, findsOneWidget);
        await tester.tap(submitButton);

        // Pump across delayed mock login response (300ms in MockAuthRepository)
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // 4. Verification: transitioned to Dashboard
        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
        expect(await tokenStorage.hasToken(), isTrue);

        // 5. Navigate to Profile and verify mock staff identity
        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();

        expect(find.text('Kader Melati'), findsOneWidget);
        expect(find.text('kader.melati@vidi-vaxly.local'), findsOneWidget);
        expect(find.text('STAFF'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);

        // 6. Sign Out
        final signOutButton = find.widgetWithText(FButton, 'Sign Out');
        expect(signOutButton, findsOneWidget);
        await tester.tap(signOutButton);
        await tester.pumpAndSettle();

        // 7. Verification: redirected back to /login and token cleared
        expect(find.text('Sign In'), findsOneWidget);
        expect(await tokenStorage.hasToken(), isFalse);
      },
    );
  });
}
