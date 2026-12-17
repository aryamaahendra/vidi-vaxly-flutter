import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/app/forui_wrapper.dart';
import 'package:my_app/app/theme.dart';

void main() {
  testWidgets('ForuiWrapper provides FTheme, FLocalizations, and child', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ForuiWrapper(
        locale: Locale('en'),
        colorTheme: ColorThemeId.obsidian,
        child: FScaffold(child: Center(child: Text('Wrapped'))),
      ),
    );

    expect(find.text('Wrapped'), findsOneWidget);

    final context = tester.element(find.text('Wrapped'));
    expect(context.theme.colors.brightness, Brightness.dark);
    expect(
      context.theme.extension<AppVisualTokens>().colorTheme,
      ColorThemeId.obsidian,
    );
  });
}
