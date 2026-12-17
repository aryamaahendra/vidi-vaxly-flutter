import 'package:my_app/core/l10n/locale_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:my_app/app/router.dart';
import 'package:my_app/app/shell/app_shell.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/outbox_guard_service.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/sync/sync_engine.dart';
import 'package:my_app/core/sync/sync_state.dart';
import 'package:my_app/features/auth/presentation/login_page.dart';
import 'package:my_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:my_app/features/profile/presentation/profile_page.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/overdue_badge_provider.dart';

import '../../helpers/forui_test_wrapper.dart';

class _FakeSyncEngineNotifier extends SyncEngine {
  _FakeSyncEngineNotifier(this._initial);
  final SyncEngineState _initial;

  @override
  SyncEngineState build() => _initial;

  void emitNotice(SyncNotice notice) {
    state = state.copyWith(lastNotice: notice);
  }
}

class _FakeSessionNotifier extends SessionNotifier {
  _FakeSessionNotifier(this._initial);
  final SessionState _initial;

  @override
  SessionState build() => _initial;
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier({this.errorToThrow, this.conflictPending});

  final Object? errorToThrow;
  final PendingCrossUserLogin? conflictPending;

  @override
  AsyncValue<void> build() => const AsyncValue.data(null);

  @override
  PendingCrossUserLogin? get pendingConflict => conflictPending;

  @override
  Future<bool> login({required String email, required String password}) async {
    if (errorToThrow != null) {
      state = AsyncValue.error(errorToThrow!, StackTrace.current);
      return false;
    }
    if (conflictPending != null) {
      return false;
    }
    return true;
  }
}

class _FakeOutboxGuardService extends OutboxGuardService {
  _FakeOutboxGuardService(this._count, AppDatabase db)
    : super(database: db, tokenStorage: TokenStorage());

  final int _count;

  @override
  Future<int> getPendingOutboxCount() async => _count;
}

Widget _buildShellWithRouter({
  required Locale locale,
  required _FakeSyncEngineNotifier syncNotifier,
}) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          for (final dest in appDestinations)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: dest.route,
                  builder: (context, state) => Center(child: Text(dest.route)),
                ),
              ],
            ),
        ],
      ),
    ],
  );

  return ForuiTestWrapper(
    overrides: [
      deviceLocaleProvider.overrideWithValue(locale),
      overdueBadgeCountProvider.overrideWith((ref) => 0),
      syncEngineProvider.overrideWith(() => syncNotifier),
    ],
    child: Router.withConfig(config: router),
  );
}

void main() {
  group('Outbox guard, re-auth, and cold-start notices (en & id)', () {
    testWidgets(
      'AppShell renders conflict banner and VISIT_ALREADY_COMMITTED notice exclusively in active locale without leaking raw message',
      (tester) async {
        final notifier = _FakeSyncEngineNotifier(
          const SyncEngineState(conflictCount: 2),
        );

        await tester.pumpWidget(
          _buildShellWithRouter(
            locale: const Locale('id'),
            syncNotifier: notifier,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('2 konflik sinkronisasi perlu ditinjau'),
          findsOneWidget,
        );
        expect(find.text('Tinjau'), findsOneWidget);
        expect(find.text('2 sync conflicts require review'), findsNothing);

        notifier.emitNotice(
          const SyncNotice(
            id: 1,
            message: 'RAW_ENGLISH_VISIT_ALREADY_COMMITTED_MSG',
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Kunjungan Sudah Tercatat'), findsOneWidget);
        expect(
          find.text(
            'Kunjungan sudah difinalisasi di server. Perubahan draf lokal dibuang karena kunjungan yang sudah difinalisasi tidak dapat diubah.',
          ),
          findsOneWidget,
        );
        expect(
          find.text('RAW_ENGLISH_VISIT_ALREADY_COMMITTED_MSG'),
          findsNothing,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(AppShell)),
          listen: false,
        );
        container.read(localeProvider.notifier).setLocale(const Locale('en'));
        await tester.pumpAndSettle();
        expect(find.text('Visit Already Committed'), findsOneWidget);
        expect(find.text('Kunjungan Sudah Tercatat'), findsNothing);
      },
    );

    testWidgets(
      'SplashScreen renders offline cold-start boot error exclusively in id without leaking raw English message',
      (tester) async {
        await tester.pumpWidget(
          ForuiTestWrapper(
            key: const ValueKey('cross_user'),
            locale: const Locale('id'),
            overrides: [
              sessionProvider.overrideWith(
                () => _FakeSessionNotifier(
                  const SessionBootError('No internet connection'),
                ),
              ),
            ],
            child: const SplashScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Koneksi Gagal'), findsOneWidget);
        expect(
          find.text(
            'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
          ),
          findsOneWidget,
        );
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.text('Keluar'), findsOneWidget);
        expect(find.text('No internet connection'), findsNothing);
      },
    );

    testWidgets(
      'LoginPage localizes 401 re-auth error and renders cross-user outbox guard dialog in id',
      (tester) async {
        final authNotifier = _FakeAuthNotifier(
          errorToThrow: const AppException(
            'RAW_SERVER_401_TOKEN_EXPIRED',
            code: AppErrorCode.unauthorized,
            statusCode: 401,
          ),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            key: const ValueKey('cross_user'),
            locale: const Locale('id'),
            overrides: [authNotifierProvider.overrideWith(() => authNotifier)],
            child: const LoginPage(),
          ),
        );
        await tester.pumpAndSettle();

        final loginFields = find.byType(FTextFormField);
        await tester.enterText(loginFields.at(0), 'staff@example.com');
        await tester.enterText(loginFields.at(1), 'password123');
        await tester.ensureVisible(find.text('Masuk'));
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        expect(find.text('RAW_SERVER_401_TOKEN_EXPIRED'), findsNothing);
        expect(
          find.text(
            'Sesi Anda telah berakhir atau kredensial tidak valid. Silakan masuk kembali.',
          ),
          findsOneWidget,
        );

        // Now test cross-user outbox guard dialog in id
        final crossUserNotifier = _FakeAuthNotifier(
          conflictPending: PendingCrossUserLogin(
            user: CurrentUser(
              id: 'user-2',
              email: 'bidan2@posyandu.id',
              name: 'Bidan Sari',
              role: UserRole.staff,
              status: UserStatus.active,
            ),
            token: 'fake-token',
            conflict: const OutboxGuardConflict(
              pendingCount: 3,
              ownerUserId: 'user-1',
            ),
          ),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            key: const ValueKey('cross_user_2'),
            locale: const Locale('id'),
            overrides: [
              authNotifierProvider.overrideWith(() => crossUserNotifier),
            ],
            child: const LoginPage(),
          ),
        );
        await tester.pumpAndSettle();

        final crossUserFields = find.byType(FTextFormField);
        await tester.enterText(crossUserFields.at(0), 'bidan2@posyandu.id');
        await tester.enterText(crossUserFields.at(1), 'password123');
        await tester.ensureVisible(find.text('Masuk'));
        await tester.tap(find.text('Masuk'));
        await tester.pumpAndSettle();

        expect(
          find.text('Catatan Belum Tersinkronisasi dari Akun Lain'),
          findsOneWidget,
        );
        expect(find.text('Buang 3 & Lanjutkan'), findsOneWidget);
        expect(
          find.text('Unsynced Records From Another Account'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ProfilePage renders manual sign-out outbox guard dialog in id',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(() => db.close());

        final user = CurrentUser(
          id: 'user-1',
          email: 'staff@example.com',
          name: 'Bidan Ayu',
          role: UserRole.staff,
          status: UserStatus.active,
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            key: const ValueKey('cross_user'),
            locale: const Locale('id'),
            overrides: [
              sessionProvider.overrideWith(
                () => _FakeSessionNotifier(SessionAuthenticated(user)),
              ),
              outboxGuardServiceProvider.overrideWithValue(
                _FakeOutboxGuardService(2, db),
              ),
            ],
            child: const ProfilePage(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Keluar'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Keluar'));
        await tester.tap(find.text('Keluar'));
        await tester.pumpAndSettle();

        expect(find.text('Catatan Belum Tersinkronisasi'), findsOneWidget);
        expect(find.text('Sinkronkan Dulu'), findsOneWidget);
        expect(find.text('Buang 2 & Keluar'), findsOneWidget);
        expect(find.text('Unsynced Records'), findsNothing);
      },
    );
  });
}
