import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/app.dart';
import 'package:my_app/core/utils/validators.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    GoogleFonts.config.allowRuntimeFetching = false;
  });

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
      await tester.pumpWidget(const ProviderScope(child: MyApp()));
      // Pump frames so initial session check finishes and router settles
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verify title and input fields are present
      expect(find.text('Welcome Back'), findsOneWidget);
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
      'Mock login navigates to home page and logout navigates back to login',
      (WidgetTester tester) async {
        await tester.pumpWidget(const ProviderScope(child: MyApp()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // With default pre-filled credentials, tap Sign In
        await tester.tap(find.text('Sign In'));
        await tester.pump();

        // Advance simulated mock auth latency (600ms)
        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();

        // Verify Home page is now rendered
        expect(find.text('You are logged in!'), findsOneWidget);
        expect(find.text('Log Out'), findsOneWidget);

        // Tap Log Out
        await tester.tap(find.text('Log Out'));
        await tester.pumpAndSettle();

        // Verify redirected back to Login page
        expect(find.text('Welcome Back'), findsOneWidget);
      },
    );
  });
}
