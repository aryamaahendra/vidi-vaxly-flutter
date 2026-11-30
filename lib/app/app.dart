import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/appearance_provider.dart';
import 'router.dart';
import 'theme.dart';

/// Main application widget configuring MaterialApp.router and dynamic theme.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final appearance = ref.watch(appearanceProvider);

    return MaterialApp.router(
      title: 'Vidi-Vaxly Clinical',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(
        appearance.variant,
        appearance.colorTheme,
        classicRadius: appearance.classicRadius,
      ),
      themeAnimationDuration: const Duration(milliseconds: 180),
      routerConfig: router,
    );
  }
}
