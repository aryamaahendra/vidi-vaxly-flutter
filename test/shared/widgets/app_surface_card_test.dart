import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:my_app/shared/widgets/app_surface_card.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('AppSurfaceCard', () {
    testWidgets('renders child inside Forui FCard without Material widgets', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ForuiTestWrapper(
          child: AppSurfaceCard(child: Text('Surface Content')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Surface Content'), findsOneWidget);
      expect(find.byType(FCard), findsOneWidget);
    });

    testWidgets('invokes onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        ForuiTestWrapper(
          child: AppSurfaceCard(
            onTap: () => tapped = true,
            child: const Text('Tap Me'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tap Me'));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });
  });
}
