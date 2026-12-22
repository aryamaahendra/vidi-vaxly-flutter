import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/app.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/database/outbox_guard_service.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/profile/presentation/profile_page.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_locale_storage.dart';
import '../../helpers/fake_token_storage.dart';

class _FakeConnectivitySource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}

class _SlowOutboxGuardService extends OutboxGuardService {
  _SlowOutboxGuardService({
    required super.database,
    required super.tokenStorage,
    required this.pendingCountCompleter,
  });

  final Completer<int> pendingCountCompleter;
  int getPendingCountCalls = 0;

  @override
  Future<int> getPendingOutboxCount() {
    getPendingCountCalls++;
    return pendingCountCompleter.future;
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'LoginPage cross-user conflict dialog is non-dismissible and supports Cancel / Discard & Continue',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-user1-1',
              userId: 'usr_1',
              type: 'create_child',
              payloadJson: '{}',
            ),
          );

      final tokenStorage = FakeTokenStorage();
      const user2 = CurrentUser(
        id: 'usr_2',
        name: 'Staff Two',
        email: 'staff2@aldol.local',
        role: UserRole.staff,
        status: UserStatus.active,
      );
      final authRepository = FakeAuthRepository(
        tokenStorage: tokenStorage,
        currentUser: user2,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            appDatabaseProvider.overrideWithValue(db),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            connectivitySourceProvider.overrideWithValue(
              _FakeConnectivitySource(),
            ),
            authRepositoryProvider.overrideWithValue(authRepository),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = find.byType(FTextFormField);
      await tester.enterText(textFields.at(0), user2.email);
      await tester.enterText(textFields.at(1), 'password123');
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();

      expect(
        find.text('Unsynced Records From Another Account'),
        findsOneWidget,
      );
      expect(await tokenStorage.hasToken(), isFalse);

      // Tapping outside barrier must NOT dismiss the dialog.
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(
        find.text('Unsynced Records From Another Account'),
        findsOneWidget,
      );

      // Cancel closes dialog and preserves User 1's outbox.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Unsynced Records From Another Account'), findsNothing);
      expect(await db.getPendingOutboxCount(), 1);
      expect(await tokenStorage.hasToken(), isFalse);

      // Submit again and tap Discard & Continue.
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard 1 & Continue'));
      await tester.pumpAndSettle();

      expect(await db.getPendingOutboxCount(), 0);
      expect(await tokenStorage.hasToken(), isTrue);
    },
  );

  testWidgets(
    'SplashScreen Sign Out enforces OutboxGuardService when outbox is non-empty',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-boot-1',
              userId: 'usr_test_staff',
              type: 'create_child',
              payloadJson: '{}',
            ),
          );

      final tokenStorage = FakeTokenStorage(accessToken: 'tok_boot');
      final authRepository = FakeAuthRepository(
        tokenStorage: tokenStorage,
        shouldFailStartup: true,
        startupException: const AppException('Unable to connect to server'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            appDatabaseProvider.overrideWithValue(db),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            connectivitySourceProvider.overrideWithValue(
              _FakeConnectivitySource(),
            ),
            authRepositoryProvider.overrideWithValue(authRepository),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Connection Failed'), findsOneWidget);

      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();

      expect(find.text('Unsynced Records'), findsOneWidget);
      expect(find.text('Discard 1 & Sign Out'), findsOneWidget);

      await tester.tap(find.text('Discard 1 & Sign Out'));
      await tester.pumpAndSettle();

      expect(await db.getPendingOutboxCount(), 0);
      expect(await tokenStorage.hasToken(), isFalse);
      expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
    },
  );

  testWidgets(
    'ProfilePage Discard & Sign Out completes logout after closing dialog',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-profile-1',
              userId: 'usr_test_staff',
              type: 'create_child',
              payloadJson: '{}',
            ),
          );

      final tokenStorage = FakeTokenStorage(accessToken: 'tok_profile');
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            appDatabaseProvider.overrideWithValue(db),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            connectivitySourceProvider.overrideWithValue(
              _FakeConnectivitySource(),
            ),
            authRepositoryProvider.overrideWithValue(authRepository),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Profile tab.
      await tester.tap(find.byIcon(RemixIcons.user_3_line));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);

      final signOutFinder = find.text('Sign Out');
      await tester.ensureVisible(signOutFinder);
      await tester.tap(signOutFinder);
      await tester.pumpAndSettle();

      expect(find.text('Discard 1 & Sign Out'), findsOneWidget);
      await tester.tap(find.text('Discard 1 & Sign Out'));
      await tester.pumpAndSettle();

      // Verifies outer ProfilePage context.mounted check succeeded and logged out.
      expect(await db.getPendingOutboxCount(), 0);
      expect(await tokenStorage.hasToken(), isFalse);
      expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
    },
  );

  testWidgets(
    'ProfilePage Sign Out ignores duplicate rapid taps while pending',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final tokenStorage = FakeTokenStorage(accessToken: 'tok_profile');
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);
      final completer = Completer<int>();
      final slowGuard = _SlowOutboxGuardService(
        database: db,
        tokenStorage: tokenStorage,
        pendingCountCompleter: completer,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            appDatabaseProvider.overrideWithValue(db),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            outboxGuardServiceProvider.overrideWithValue(slowGuard),
            connectivitySourceProvider.overrideWithValue(
              _FakeConnectivitySource(),
            ),
            authRepositoryProvider.overrideWithValue(authRepository),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(RemixIcons.user_3_line));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);

      final signOutFinder = find.text('Sign Out');
      await tester.ensureVisible(signOutFinder);
      await tester.tap(signOutFinder);
      await tester.pump();
      await tester.tap(signOutFinder);
      await tester.pump();

      expect(slowGuard.getPendingCountCalls, 1);

      completer.complete(1);
      await tester.pumpAndSettle();

      expect(find.text('Unsynced Records'), findsOneWidget);
    },
  );
}
