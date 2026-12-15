import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/session_provider.dart';
import '../core/database/outbox_guard_service.dart';
import '../core/l10n/error_localizer.dart';
import '../core/l10n/l10n_extensions.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/children/presentation/views/child_detail_screen.dart';
import '../features/children/presentation/views/children_screen.dart';
import '../features/children/presentation/views/edit_child_screen.dart';
import '../features/children/presentation/views/fullscreen_kms_screen.dart';
import '../features/children/presentation/views/register_child_screen.dart';
import '../features/home/presentation/home_page.dart';
import '../features/profile/presentation/profile_page.dart';
import '../features/scan/presentation/views/scan_screen.dart';
import '../features/visits/presentation/views/edit_visit_draft_screen.dart';
import '../features/visits/presentation/views/new_visit_screen.dart';
import '../features/overdue/presentation/views/overdue_screen.dart';
import '../features/schedules/presentation/views/schedules_screen.dart';
import '../features/schedules/presentation/views/schedule_detail_screen.dart';
import '../features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/content_constraint.dart';
import 'shell/app_shell.dart';
import 'theme.dart';

/// Screen displayed while checking initial authentication state on cold start,
/// or when cold-start encounters a transient network error (`bootError`).
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(sessionProvider);
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: switch (sessionState) {
          SessionBootError(:final message, :final error) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ContentConstraint(
                maxWidth: 400,
                child: AppSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: tokens.coralSoft,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: tokens.borderWidth,
                            ),
                          ),
                          child: Icon(
                            FLucideIcons.cloudOff,
                            size: 26,
                            color: tokens.crimson,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        l10n.splashConnectionFailed,
                        style: AppTheme.displayTextStyle(context, fontSize: 22),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error != null
                            ? localizeError(error, l10n)
                            : (message == 'No internet connection'
                                  ? l10n.errorNetwork
                                  : l10n.errorGeneric),
                        style: typography.body.md.copyWith(
                          color: tokens.inkMuted,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FButton(
                        size: FButtonSizeVariant.lg,
                        onPress: () => ref
                            .read(sessionProvider.notifier)
                            .retryStartupCheck(),
                        prefix: const Icon(FLucideIcons.refreshCw, size: 18),
                        child: Text(l10n.commonRetry),
                      ),
                      const SizedBox(height: 10),
                      FButton(
                        variant: FButtonVariant.outline,
                        size: FButtonSizeVariant.lg,
                        onPress: () => _handleBootErrorSignOut(context, ref),
                        prefix: const Icon(FLucideIcons.logOut, size: 18),
                        child: Text(l10n.commonSignOut),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _ => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
                    ),
                    child: const BrandMark(size: 44),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Vidi-Vaxly',
                    style: AppTheme.displayTextStyle(context, fontSize: 24),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.splashVerifyingSession,
                    style: typography.body.sm.copyWith(color: tokens.inkMuted),
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: FCircularProgress(),
                  ),
                ],
              ),
            ),
          ),
        },
      ),
    );
  }

  Future<void> _handleBootErrorSignOut(
    BuildContext context,
    WidgetRef ref,
  ) async {
    int pendingCount = 0;
    OutboxGuardService? guard;
    try {
      final loadedGuard = ref.read(outboxGuardServiceProvider);
      guard = loadedGuard;
      pendingCount = await loadedGuard.getPendingOutboxCount();
    } catch (_) {
      // Fallback when local DB is unavailable (e.g. unmocked widget tests).
      guard = null;
    }
    if (!context.mounted) return;

    if (pendingCount == 0) {
      if (guard != null) {
        try {
          await guard.discardAndClearLocalData();
        } catch (_) {}
      }
      if (!context.mounted) return;
      await ref.read(sessionProvider.notifier).logout();
      return;
    }

    await showFDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext, style, animation) => PopScope(
        canPop: false,
        child: FDialog(
          animation: animation,
          builder: (dialogBodyContext, style) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dialogBodyContext.l10n.outboxUnsyncedTitle,
                  style: dialogBodyContext.theme.typography.body.lg,
                ),
                const SizedBox(height: 8),
                Text(
                  dialogBodyContext.l10n.outboxSplashDiscardPrompt(
                    pendingCount,
                  ),
                  style: dialogBodyContext.theme.typography.body.sm,
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: Text(dialogBodyContext.l10n.commonCancel),
                    ),
                    FButton(
                      variant: FButtonVariant.destructive,
                      onPress: () async {
                        Navigator.of(dialogContext).pop();
                        if (guard != null) {
                          await guard.discardAndClearLocalData();
                        }
                        if (!context.mounted) return;
                        await ref.read(sessionProvider.notifier).logout();
                      },
                      child: Text(
                        dialogBodyContext.l10n.outboxDiscardAndSignOut(
                          pendingCount,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bridges Riverpod session status changes to GoRouter's refreshListenable.
class RouterRefreshNotifier extends ChangeNotifier {
  RouterRefreshNotifier(Ref ref) {
    ref.listen<SessionState>(
      sessionProvider,
      (previous, next) => notifyListeners(),
    );
  }
}

/// Central routing configuration with auth redirects and adaptive StatefulShellRoute.
final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final isSplash = state.matchedLocation == '/splash';
      final isLoggingIn = state.matchedLocation == '/login';

      return switch (session) {
        // While checking session or holding boot error, stay on splash screen
        SessionUnknown() || SessionBootError() => isSplash ? null : '/splash',

        // Redirect unauthenticated users to /login
        SessionUnauthenticated() => isLoggingIn ? null : '/login',

        // Redirect authenticated users away from /login or /splash to /home
        SessionAuthenticated() => (isLoggingIn || isSplash) ? '/home' : null,
      };
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          // 1. Dashboard Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomePage(),
              ),
              GoRoute(
                path: '/sync-conflicts',
                builder: (context, state) => const SyncConflictsScreen(),
              ),
              GoRoute(
                path: '/schedules',
                builder: (context, state) => const SchedulesScreen(),
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = state.pathParameters['id'] ?? '';
                      return ScheduleDetailScreen(scheduleId: id);
                    },
                  ),
                ],
              ),
            ],
          ),
          // 2. Scanner Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/scan',
                builder: (context, state) => const ScanScreen(),
                routes: [
                  GoRoute(
                    path: 'walk-in/:medicalRecordId',
                    builder: (context, state) {
                      final medicalRecordId =
                          state.pathParameters['medicalRecordId'] ?? '';
                      return NewVisitScreen(
                        childId: '',
                        childMedicalRecordId: medicalRecordId,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          // 3. Children Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/children',
                builder: (context, state) => const ChildrenScreen(),
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) => const RegisterChildScreen(),
                  ),
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = state.pathParameters['id'] ?? '';
                      return ChildDetailScreen(childId: id);
                    },
                    routes: [
                      GoRoute(
                        path: 'edit',
                        builder: (context, state) {
                          final id = state.pathParameters['id'] ?? '';
                          return EditChildScreen(childId: id);
                        },
                      ),
                      GoRoute(
                        path: 'kms',
                        builder: (context, state) {
                          final id = state.pathParameters['id'] ?? '';
                          return FullscreenKmsScreen(childId: id);
                        },
                      ),
                      GoRoute(
                        path: 'visits/new',
                        builder: (context, state) {
                          final id = state.pathParameters['id'] ?? '';
                          return NewVisitScreen(childId: id);
                        },
                      ),
                      GoRoute(
                        path: 'visits/:visitId/edit',
                        builder: (context, state) {
                          final id = state.pathParameters['id'] ?? '';
                          final visitId = state.pathParameters['visitId'] ?? '';
                          return EditVisitDraftScreen(
                            childId: id,
                            visitId: visitId,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          // 4. Overdue Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/overdue',
                builder: (context, state) => const OverdueScreen(),
              ),
            ],
          ),
          // 5. Profile Branch
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
