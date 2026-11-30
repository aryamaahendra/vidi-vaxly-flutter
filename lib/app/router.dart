import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/session_provider.dart';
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
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/appearance_switcher.dart';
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
    final theme = Theme.of(context);
    final tokens = context.visualTokens;

    return Scaffold(
      body: SafeArea(
        child: switch (sessionState) {
          SessionBootError(:final message) => Stack(
            children: [
              const Positioned(
                top: 16,
                right: 16,
                child: CompactAppearanceButton(iconOnly: true),
              ),
              Center(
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
                              width: tokens.isSoft ? 56 : 48,
                              height: tokens.isSoft ? 56 : 48,
                              decoration: BoxDecoration(
                                color: tokens.coralSoft,
                                borderRadius: BorderRadius.circular(
                                  tokens.isSoft ? 20 : 6,
                                ),
                                border: tokens.isSoft
                                    ? null
                                    : Border.all(
                                        color: tokens.borderColor,
                                        width: tokens.borderWidth,
                                      ),
                              ),
                              child: Icon(
                                Icons.cloud_off_rounded,
                                size: 26,
                                color: tokens.crimson,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Connection Failed',
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: 22,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            message,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.inkMuted,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 24),
                          FilledButton.icon(
                            onPressed: () => ref
                                .read(sessionProvider.notifier)
                                .retryStartupCheck(),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Retry'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            onPressed: () =>
                                ref.read(sessionProvider.notifier).logout(),
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: const Text('Sign Out'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          _ => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: EdgeInsets.all(tokens.isSoft ? 16 : 12),
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(
                        tokens.isSoft ? 28 : 10,
                      ),
                      border: Border.all(
                        color: tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
                      boxShadow: tokens.isSoft ? tokens.floatShadows : const [],
                    ),
                    child: BrandMark(size: tokens.isSoft ? 48 : 44),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Vidi-Vaxly',
                    style: AppTheme.displayTextStyle(context, fontSize: 24),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Verifying clinical session...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: tokens.isSoft ? tokens.primary : tokens.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        },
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
