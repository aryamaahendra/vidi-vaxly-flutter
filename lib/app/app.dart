import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';
import 'theme.dart';

/// Main application widget configuring MaterialApp.router, theme,
/// and a debug-mode phone-width constraint for desktop testing.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  static bool get _isDesktop {
    if (kIsWeb) return false;
    return Platform.isLinux || Platform.isMacOS || Platform.isWindows;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'My App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      builder: (context, child) {
        // In debug mode on desktop platforms, center the content and clamp
        // the width to 480px so it simulates a mobile phone viewport.
        if (kDebugMode && _isDesktop && child != null) {
          return Scaffold(
            backgroundColor: const Color(0xFF1E1E2E),
            body: Center(
              child: ClipRect(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 480),
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 24,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            ),
          );
        }

        return child ?? const SizedBox.shrink();
      },
    );
  }
}
