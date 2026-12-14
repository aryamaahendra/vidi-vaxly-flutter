import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/config/app_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _installGlobalErrorHandlers();
  AppConfig.validateForStartup();
  // Offline-first app: never fetch Google Fonts over the network at runtime.
  GoogleFonts.config.allowRuntimeFetching = false;
  runApp(const ProviderScope(child: MyApp()));
}

void _installGlobalErrorHandlers() {
  FlutterError.onError = (details) {
    if (kDebugMode) {
      FlutterError.presentError(details);
    } else {
      // Log only the exception type in release so patient/clinical data is never exposed.
      debugPrint('Unhandled FlutterError (${details.exception.runtimeType})');
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      debugPrint('Unhandled async error: $error\n$stack');
    } else {
      debugPrint('Unhandled async error (${error.runtimeType})');
    }
    return true;
  };

  if (kReleaseMode) {
    ErrorWidget.builder = (details) => const Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Something went wrong displaying this section. '
            'Please try again or restart the app.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
