import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/appearance_provider.dart';
import 'router.dart';
import 'theme.dart';

/// Main application widget configuring the invisible MaterialApp.router shell
/// with Forui localizations and dynamic Forui + Material themes.
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final appearance = ref.watch(appearanceProvider);
    final foruiTheme = AppTheme.buildForui(appearance.colorTheme);

    return MaterialApp.router(
      title: 'Vidi-Vaxly Clinical',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: FLocalizations.localizationsDelegates,
      supportedLocales: FLocalizations.supportedLocales,
      // Keep the existing Material theme during incremental migration so
      // unmigrated Material screens retain their visual tokens and extensions.
      theme: AppTheme.build(appearance.colorTheme),
      themeAnimationDuration: const Duration(milliseconds: 180),
      builder: (context, child) => FTheme(
        data: foruiTheme,
        child: FToaster(child: child ?? const SizedBox.shrink()),
      ),
      routerConfig: router,
    );
  }
}
