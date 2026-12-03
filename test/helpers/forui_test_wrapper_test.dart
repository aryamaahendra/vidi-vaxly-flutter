import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:my_app/app/theme.dart';

import 'forui_test_wrapper.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('ForuiTestWrapper', () {
    testWidgets('provides Forui theme, FLocalizations, and clinical colors', (
      tester,
    ) async {
      late FThemeData capturedTheme;
      FLocalizations? capturedLocalizations;

      await tester.pumpWidget(
        ForuiTestWrapper(
          colorTheme: ColorThemeId.obsidian,
          child: Builder(
            builder: (context) {
              capturedTheme = context.theme;
              capturedLocalizations = FLocalizations.of(context);
              return const Text('wrapped');
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('wrapped'), findsOneWidget);
      expect(capturedTheme.colors.brightness, Brightness.dark);
      expect(
        capturedTheme.extension<ClinicalStatusColors>().overdue,
        AppVisualTokens.resolve(ColorThemeId.obsidian).crimson,
      );
      expect(capturedLocalizations, isNotNull);
    });
  });
}
