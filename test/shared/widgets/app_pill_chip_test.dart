import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:aldol/app/forui_wrapper.dart';
import 'package:aldol/shared/widgets/app_pill_chip.dart';
import 'package:remixicon/remixicon.dart';

void main() {
  testWidgets('AppPillChip renders label, leading widget, and handles tap', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      ForuiWrapper(
        locale: const Locale('en'),
        child: FScaffold(
          child: Center(
            child: AppPillChip(
              label: 'All',
              selected: true,
              backgroundColor: const Color(0xFFDFF5EE),
              foregroundColor: const Color(0xFF09685A),
              borderColor: const Color(0xFF09685A),
              leading: const Icon(RemixIcons.check_line),
              onPress: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('All'), findsOneWidget);
    expect(find.byIcon(RemixIcons.check_line), findsOneWidget);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    expect(tapped, isTrue);
  });
}
