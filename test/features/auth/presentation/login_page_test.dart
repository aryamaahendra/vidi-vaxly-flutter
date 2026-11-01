import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/app.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/utils/validators.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';

import '../../../helpers/fake_auth_repository.dart';
import '../../../helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Widget buildApp({
    required TokenStorage tokenStorage,
    required AuthRepository authRepository,
  }) {
    return ProviderScope(
      overrides: [
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(authRepository),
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
      expect(find.text('Vidi-Vaxly Clinical'), findsOneWidget);
      expect(find.text('Email Address'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      // Clear default values
      final textFields = find.byType(TextFormField);
      expect(textFields, findsNWidgets(2));
      await tester.enterText(textFields.at(0), '');
      await tester.enterText(textFields.at(1), '');
      await tester.pump();

      // Tap Sign In
      await tester.tap(find.text('Sign In'));
      await tester.pump();

      // Validation errors should be shown
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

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
        final textFields = find.byType(TextFormField);
        await tester.enterText(textFields.at(0), 'staff@vidi-vaxly.local');
        await tester.enterText(textFields.at(1), 'password123');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        // Verify Dashboard page is now rendered
        expect(find.text('Home Dashboard'), findsOneWidget);

        // Navigate to Profile to Sign Out
        await tester.tap(find.byIcon(Icons.person_outline));
        await tester.pumpAndSettle();
        // Tap Sign Out on profile page
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();

        // Verify redirected back to Login page
        expect(find.text('Vidi-Vaxly Clinical'), findsOneWidget);
      },
    );
  });
}
