import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/l10n/locale_provider.dart';
import '../core/sync/sync_engine.dart';
import '../core/theme/appearance_provider.dart';
import '../l10n/app_localizations.dart';
import 'router.dart';
import 'theme.dart';

/// Main application widget configuring the invisible MaterialApp.router shell
/// with Forui localizations and dynamic Forui + Material themes.
class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        unawaited(ref.read(syncEngineProvider.notifier).onAppResumed());
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    final appearance = ref.watch(appearanceProvider);
    final locale = ref.watch(localeProvider);
    final foruiTheme = AppTheme.buildForui(appearance.colorTheme);

    return MaterialApp.router(
      title: 'AlDol – Aplikasi Imunisasi Dolo',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: false,
      ),
      locale: locale,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...FLocalizations.localizationsDelegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: foruiTheme.toApproximateMaterialTheme(),
      themeAnimationDuration: const Duration(milliseconds: 180),
      builder: (context, child) => FTheme(
        data: foruiTheme,
        child: FToaster(child: child ?? const SizedBox.shrink()),
      ),
      routerConfig: router,
    );
  }
}
