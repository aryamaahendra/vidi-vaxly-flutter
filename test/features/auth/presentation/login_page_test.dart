import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/app.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/l10n/locale_provider.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/utils/validators.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/models/paginated_children.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';

import '../../../helpers/fake_auth_repository.dart';
import '../../../helpers/fake_children_repository.dart';
import '../../../helpers/fake_overdue_repository.dart';
import '../../../helpers/fake_locale_storage.dart';
import '../../../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildApp({
    required TokenStorage tokenStorage,
    required AuthRepository authRepository,
    ChildrenRepository? childrenRepository,
    OverdueRepository? overdueRepository,
  }) {
    return ProviderScope(
      overrides: [
        fakeLocaleStorageOverride,
        deviceLocaleProvider.overrideWithValue(const Locale('en')),
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(authRepository),
        childrenRepositoryProvider.overrideWithValue(
          childrenRepository ?? FakeChildrenRepository(),
        ),
        overdueRepositoryProvider.overrideWithValue(
          overdueRepository ?? FakeOverdueRepository(),
        ),
      ],
      child: const MyApp(),
    );
  }

  group('Login Form Validation', () {
    test('Validates email formatting correctly', () {
      expect(Validators.validateEmail(null), 'Please enter your email');
      expect(Validators.validateEmail(''), 'Please enter your email');
      expect(
        Validators.validateEmail('invalid-email'),
        'Please enter a valid email address',
      );
      expect(Validators.validateEmail('user@example.com'), isNull);
    });

    test('Validates password length correctly', () {
      expect(Validators.validatePassword(null), 'Please enter your password');
      expect(Validators.validatePassword(''), 'Please enter your password');
      expect(
        Validators.validatePassword('123'),
        'Password must be at least 6 characters',
      );
      expect(Validators.validatePassword('secret123'), isNull);
    });

    testWidgets('Displays login UI and validates empty inputs', (
      WidgetTester tester,
    ) async {
      final tokenStorage = FakeTokenStorage();
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      await tester.pumpWidget(
        buildApp(tokenStorage: tokenStorage, authRepository: authRepository),
      );
      await tester.pumpAndSettle();

      // Verify title and input fields are present
      expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      // Clear default values
      final textFields = find.byType(FTextFormField);
      expect(textFields, findsNWidgets(2));
      await tester.enterText(textFields.at(0), '');
      await tester.enterText(textFields.at(1), '');
      await tester.pump();

      // Tap Sign In
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      // Validation errors should be shown
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets(
      'Displays inline error banner on login failure and keeps user on login screen',
      (WidgetTester tester) async {
        final tokenStorage = FakeTokenStorage();
        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          shouldFailLogin: true,
          errorMessage: 'Invalid email or password',
        );

        await tester.pumpWidget(
          buildApp(tokenStorage: tokenStorage, authRepository: authRepository),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(FTextFormField);
        await tester.enterText(textFields.at(0), 'staff@aldol.local');
        await tester.enterText(textFields.at(1), 'wrongpass');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
        expect(await tokenStorage.hasToken(), isFalse);
      },
    );

    testWidgets(
      'Login immediately populates facilities on Dashboard and Profile without restart',
      (WidgetTester tester) async {
        final tokenStorage = FakeTokenStorage();
        const userWithFacility = CurrentUser(
          id: 'usr_assigned_staff',
          name: 'Bidan Siti',
          email: 'siti@posyandu.id',
          role: UserRole.staff,
          status: UserStatus.active,
          facilities: [
            AssignedFacility(
              id: 'fac_melati',
              name: 'Posyandu Melati',
              type: FacilityType.posyandu,
              code: 'POS-01',
            ),
          ],
        );
        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: userWithFacility,
        );
        final childrenRepo = FakeChildrenRepository(
          childrenList: const PaginatedChildren(
            items: [],
            total: 0,
            page: 1,
            pageSize: 5,
            totalPages: 0,
          ),
        );
        final overdueRepo = FakeOverdueRepository(
          overdueResponse: const OverdueListResponse(
            items: [],
            total: 0,
            page: 1,
            pageSize: 5,
            totalPages: 0,
            hasNextPage: false,
            hasPreviousPage: false,
          ),
        );

        await tester.pumpWidget(
          buildApp(
            tokenStorage: tokenStorage,
            authRepository: authRepository,
            childrenRepository: childrenRepo,
            overdueRepository: overdueRepo,
          ),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(FTextFormField);
        await tester.enterText(textFields.at(0), 'siti@posyandu.id');
        await tester.enterText(textFields.at(1), 'password123');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        // Check Dashboard
        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
        expect(
          find.text('No assigned facilities. Contact your administrator.'),
          findsNothing,
        );
        expect(find.text('Assigned Facilities'), findsOneWidget);
        expect(find.text('1'), findsWidgets);

        // Check Profile
        await tester.tap(find.byIcon(RemixIcons.user_3_line));
        await tester.pumpAndSettle();

        expect(find.text('Posyandu Melati'), findsOneWidget);
        expect(find.text('Bidan Siti'), findsOneWidget);
      },
    );

    testWidgets(
      'Login navigates to home page and logout navigates back to login',
      (WidgetTester tester) async {
        final tokenStorage = FakeTokenStorage();
        final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

        await tester.pumpWidget(
          buildApp(tokenStorage: tokenStorage, authRepository: authRepository),
        );
        await tester.pumpAndSettle();

        // Enter valid credentials and tap Sign In
        final textFields = find.byType(FTextFormField);
        await tester.enterText(textFields.at(0), 'staff@aldol.local');
        await tester.enterText(textFields.at(1), 'password123');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        // Verify Dashboard page is now rendered
        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );

        // Navigate to Profile to Sign Out
        await tester.tap(find.byIcon(RemixIcons.user_3_line));
        await tester.pumpAndSettle();
        // Tap Sign Out on profile page
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();

        // Verify redirected back to Login page
        expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
      },
    );

    testWidgets(
      'Password field is obscured by default and toggles visibility on tap',
      (WidgetTester tester) async {
        final tokenStorage = FakeTokenStorage();
        final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

        await tester.pumpWidget(
          buildApp(tokenStorage: tokenStorage, authRepository: authRepository),
        );
        await tester.pumpAndSettle();

        final editableTexts = tester.widgetList<EditableText>(
          find.byType(EditableText),
        );
        expect(editableTexts.elementAt(1).obscureText, isTrue);

        await tester.tap(find.byIcon(RemixIcons.eye_off_line));
        await tester.pumpAndSettle();

        final updatedEditableTexts = tester.widgetList<EditableText>(
          find.byType(EditableText),
        );
        expect(updatedEditableTexts.elementAt(1).obscureText, isFalse);
        expect(find.byIcon(RemixIcons.eye_line), findsOneWidget);
      },
    );

    testWidgets(
      'Login screen renders without overflow at 400, 700, 1000, 1400 px and large text scaling',
      (WidgetTester tester) async {
        final tokenStorage = FakeTokenStorage();
        final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

        for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
          tester.view.physicalSize = Size(width, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: buildApp(
                tokenStorage: tokenStorage,
                authRepository: authRepository,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
          expect(find.text('Sign In'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'LanguageSwitcher switches Login UI and validation messages live between English and Bahasa Indonesia',
      (WidgetTester tester) async {
        final tokenStorage = FakeTokenStorage();
        final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

        await tester.pumpWidget(
          buildApp(tokenStorage: tokenStorage, authRepository: authRepository),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bahasa Indonesia'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
        expect(find.text('Email Address'), findsOneWidget);
        expect(find.text('Password'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);

        // Switch live to Bahasa Indonesia.
        await tester.tap(find.text('Bahasa Indonesia'));
        await tester.pumpAndSettle();

        // Native switcher labels stay unchanged.
        expect(find.text('Bahasa Indonesia'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);

        // Login UI updates immediately without restart.
        expect(
          find.text('Selamat datang kembali,\nTenaga Kesehatan.'),
          findsOneWidget,
        );
        expect(find.text('Alamat Email'), findsOneWidget);
        expect(find.text('Kata Sandi'), findsOneWidget);
        expect(find.text('Masuk'), findsOneWidget);

        // Trigger validation in Bahasa Indonesia.
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();
        expect(find.text('Masukkan email Anda'), findsOneWidget);
        expect(find.text('Masukkan kata sandi Anda'), findsOneWidget);

        // Switch live back to English.
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();
        expect(find.text('Masukkan email Anda'), findsNothing);
        expect(find.text('Masukkan kata sandi Anda'), findsNothing);
        expect(find.text('Please enter your email'), findsOneWidget);
        expect(find.text('Please enter your password'), findsOneWidget);

        expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
      },
    );
  });
}
