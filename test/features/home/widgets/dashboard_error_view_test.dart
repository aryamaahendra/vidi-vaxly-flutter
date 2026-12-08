import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/home/presentation/widgets/dashboard_error_view.dart';

import '../../../helpers/forui_test_wrapper.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const sampleError = AppException(
    'No internet connection',
    code: AppErrorCode.networkError,
    statusCode: 503,
    rawCode: 'SERVICE_UNAVAILABLE',
  );

  for (final theme in [ColorThemeId.sage, ColorThemeId.obsidian]) {
    testWidgets(
      'renders diagnostic dossier in ${theme.name} theme and retries',
      (tester) async {
        var retried = false;

        await tester.pumpWidget(
          ForuiTestWrapper(
            colorTheme: theme,
            child: DashboardErrorView(
              error: sampleError,
              onRetry: () => retried = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('SYNC ERROR'), findsOneWidget);
        expect(find.text('HTTP 503 • SERVICE_UNAVAILABLE'), findsOneWidget);
        expect(find.text('Failed to load field dashboard'), findsOneWidget);
        expect(find.text('No internet connection'), findsOneWidget);

        await tester.tap(find.byKey(const Key('dashboard_retry_button')));
        await tester.pumpAndSettle();
        expect(retried, isTrue);
      },
    );
  }
}
