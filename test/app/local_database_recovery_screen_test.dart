import 'dart:io';

import 'package:drift/drift.dart' show LazyDatabase;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:aldol/app/app.dart';
import 'package:aldol/app/shell/app_shell.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/database/database_key_storage.dart';
import 'package:aldol/core/l10n/locale_provider.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_locale_storage.dart';
import '../helpers/fake_token_storage.dart';
import '../helpers/forui_test_wrapper.dart';

class _ControlledDatabaseRecoveryNotifier extends DatabaseRecoveryNotifier {
  _ControlledDatabaseRecoveryNotifier({
    required this.initial,
    required this.retryResult,
  });

  final DatabaseRecoveryState initial;
  final bool retryResult;
  int retryCalls = 0;
  int resetCalls = 0;

  @override
  DatabaseRecoveryState build() => initial;

  @override
  Future<bool> retryOpen() async {
    retryCalls++;
    if (retryResult) {
      state = const DatabaseRecoveryState.ok();
    }
    return retryResult;
  }

  @override
  Future<void> resetLocalDatabase() async {
    resetCalls++;
    ref.read(databaseRecreatedProvider.notifier).markRecreated();
    ref.read(databaseResetNoticeProvider.notifier).markPending();
    state = const DatabaseRecoveryState.ok();
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('LocalDatabaseRecoveryScreen (C1)', () {
    testWidgets(
      'gates root MyApp when unreadable, retries cleanly, and supports EN/ID at 400px & 700px',
      (tester) async {
        for (final width in [400.0, 700.0]) {
          await tester.binding.setSurfaceSize(Size(width, 900));
          final recovery = _ControlledDatabaseRecoveryNotifier(
            initial: const DatabaseRecoveryState.unreadable(
              error: 'keystore error',
            ),
            retryResult: true,
          );

          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey('recovery_scope_$width'),
              overrides: [
                fakeLocaleStorageOverride,
                deviceLocaleProvider.overrideWithValue(const Locale('en')),
                authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
                tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
                databaseExecutorProvider.overrideWithValue(
                  NativeDatabase.memory(),
                ),
                databaseRecoveryProvider.overrideWith(() => recovery),
              ],
              child: const MyApp(),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('local_db_recovery_screen')),
            findsOneWidget,
          );
          expect(find.text('Local Database Unavailable'), findsOneWidget);

          final context = tester.element(
            find.byKey(const Key('local_db_recovery_screen')),
          );
          ProviderScope.containerOf(context)
              .read(localeProvider.notifier)
              .setLocale(const Locale('id'));
          await tester.pumpAndSettle();
          expect(
            find.text('Basis Data Lokal Tidak Dapat Dibuka'),
            findsOneWidget,
          );

          await tester.tap(find.byKey(const Key('db_recovery_retry_button')));
          await tester.pumpAndSettle();
          expect(recovery.retryCalls, 1);
          expect(
            find.byKey(const Key('local_db_recovery_screen')),
            findsNothing,
          );
        }
        await tester.binding.setSurfaceSize(null);
      },
    );

    testWidgets(
      'shows error banner on failed retry and requires explicit destructive confirmation before reset',
      (tester) async {
        final recovery = _ControlledDatabaseRecoveryNotifier(
          initial: const DatabaseRecoveryState.unreadable(error: 'corrupt'),
          retryResult: false,
        );

        late ProviderContainer container;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              deviceLocaleProvider.overrideWithValue(const Locale('en')),
              authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
              tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              databaseRecoveryProvider.overrideWith(() => recovery),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();
        container = ProviderScope.containerOf(
          tester.element(find.byKey(const Key('local_db_recovery_screen'))),
        );

        // Failed retry keeps recovery gate visible with danger alert.
        await tester.tap(find.byKey(const Key('db_recovery_retry_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('db_recovery_error_banner')),
          findsOneWidget,
        );
        expect(recovery.resetCalls, 0);

        // Tapping Reset opens destructive confirmation dialog first (does not wipe yet).
        await tester.ensureVisible(
          find.byKey(const Key('db_recovery_reset_button')),
        );
        await tester.tap(find.byKey(const Key('db_recovery_reset_button')));
        await tester.pumpAndSettle();
        expect(find.text('Reset Local Data?'), findsOneWidget);
        expect(recovery.resetCalls, 0);

        // Cancel keeps recovery gate and does not reset.
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(recovery.resetCalls, 0);
        expect(
          find.byKey(const Key('local_db_recovery_screen')),
          findsOneWidget,
        );

        // Confirm actually resets and schedules post-reset notice.
        await tester.ensureVisible(
          find.byKey(const Key('db_recovery_reset_button')),
        );
        await tester.tap(find.byKey(const Key('db_recovery_reset_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('db_recovery_confirm_reset_button')),
        );
        await tester.tap(
          find.byKey(const Key('db_recovery_confirm_reset_button')),
        );
        await tester.pumpAndSettle();

        expect(recovery.resetCalls, 1);
        expect(container.read(databaseResetNoticeProvider), isTrue);
        expect(find.byKey(const Key('local_db_recovery_screen')), findsNothing);
      },
    );

    testWidgets(
      'AppShell displays post-reset warning toast when databaseResetNoticeProvider is true and clears it',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/home',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (context, state, shell) =>
                  AppShell(navigationShell: shell),
              branches: [
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/home',
                      builder: (context, state) => const Text('Home Body'),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/scan',
                      builder: (context, state) => const Text('Scan'),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/children',
                      builder: (context, state) => const Text('Children'),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/overdue',
                      builder: (context, state) => const Text('Overdue'),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/profile',
                      builder: (context, state) => const Text('Profile'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('en'),
            overrides: [
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              databaseResetNoticeProvider.overrideWith(
                _InitiallyTrueNotice.new,
              ),
            ],
            child: Builder(
              builder: (context) => SizedBox.expand(
                child: Router(
                  routerDelegate: router.routerDelegate,
                  routeInformationParser: router.routeInformationParser,
                  routeInformationProvider: router.routeInformationProvider,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Local data was reset'), findsOneWidget);
        final container = ProviderScope.containerOf(
          tester.element(find.text('Home Body')),
        );
        expect(container.read(databaseResetNoticeProvider), isFalse);
      },
    );

    test('DatabaseRecoveryNotifier.retryOpen keeps state unreadable until open succeeds', () async {
      var shouldFail = true;
      final container = ProviderContainer(
        overrides: [
          databaseExecutorProvider.overrideWith((ref) {
            if (shouldFail) {
              return LazyDatabase(() async {
                final err = StateError('still locked');
                ref.read(databaseRecoveryProvider.notifier).markUnreadable(err);
                throw err;
              });
            }
            return NativeDatabase.memory();
          }),
        ],
      );
      addTearDown(container.dispose);

      final emitted = <bool>[];
      container.listen<DatabaseRecoveryState>(
        databaseRecoveryProvider,
        (prev, next) => emitted.add(next.isUnreadable),
        fireImmediately: false,
      );

      container
          .read(databaseRecoveryProvider.notifier)
          .markUnreadable(StateError('initial'));
      expect(container.read(databaseRecoveryProvider).isUnreadable, isTrue);
      emitted.clear();

      final firstAttempt = await container
          .read(databaseRecoveryProvider.notifier)
          .retryOpen();
      expect(firstAttempt, isFalse);
      expect(container.read(databaseRecoveryProvider).isUnreadable, isTrue);
      // Never flashes ok() mid-retry when opening fails.
      expect(emitted.contains(false), isFalse);

      shouldFail = false;
      final secondAttempt = await container
          .read(databaseRecoveryProvider.notifier)
          .retryOpen();
      expect(secondAttempt, isTrue);
      expect(container.read(databaseRecoveryProvider).isUnreadable, isFalse);
    });

    test('DatabaseRecoveryNotifier.resetLocalDatabase invalidates executor before marking recreated', () async {
      final tempDir = await Directory.systemTemp.createTemp('aldol_rec_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/$encryptedDatabaseFileName');
      await dbFile.writeAsString('corrupt-bytes');

      final container = ProviderContainer(
        overrides: [
          databaseDirectoryProvider.overrideWithValue(() async => tempDir),
          databaseKeyStorageProvider.overrideWithValue(_FakeKeyStorage()),
          databaseExecutorProvider.overrideWith(
            (ref) => NativeDatabase.memory(),
          ),
        ],
      );
      addTearDown(container.dispose);

      final oldDb = container.read(appDatabaseProvider);
      AppDatabase? dbSeenByRecreatedListener;
      container.listen<bool>(databaseRecreatedProvider, (prev, next) {
        if (next) {
          dbSeenByRecreatedListener = container.read(appDatabaseProvider);
        }
      });

      await container
          .read(databaseRecoveryProvider.notifier)
          .resetLocalDatabase();

      expect(await dbFile.exists(), isFalse);
      expect(dbSeenByRecreatedListener, isNotNull);
      expect(identical(dbSeenByRecreatedListener, oldDb), isFalse);
      expect(container.read(databaseResetNoticeProvider), isTrue);
      expect(container.read(databaseRecoveryProvider).isUnreadable, isFalse);
    });
  });
}

class _FakeKeyStorage extends DatabaseKeyStorage {
  String _key =
      '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

  @override
  Future<String?> readKey() async => _key;

  @override
  Future<String> getOrCreateKey() async => _key;

  @override
  Future<String> regenerateKey() async {
    _key = 'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
    return _key;
  }
}

class _InitiallyTrueNotice extends DatabaseResetNoticeNotifier {
  @override
  bool build() => true;
}
