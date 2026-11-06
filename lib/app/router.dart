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
import 'shell/app_shell.dart';

/// Screen displayed while checking initial authentication state on cold start,
/// or when cold-start encounters a transient network error (`bootError`).
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionState = ref.watch(sessionProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: Center(
        child: switch (sessionState) {
          SessionBootError(:final message) => Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 64,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Connection Failed',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          ref.read(sessionProvider.notifier).logout(),
                      child: const Text('Sign Out'),
                    ),
                    const SizedBox(width: 16),
                    FilledButton(
                      onPressed: () => ref
                          .read(sessionProvider.notifier)
                          .retryStartupCheck(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _ => const CircularProgressIndicator(),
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
