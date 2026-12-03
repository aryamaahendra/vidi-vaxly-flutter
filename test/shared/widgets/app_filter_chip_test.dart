import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/widgets/app_filter_chip.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  testWidgets(
    'AppFilterChip renders label, toggles multi-select state, and meets 48x48 touch target on 400px width',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var selectedA = false;
      var selectedB = true;

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return Center(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    AppFilterChip(
                      key: const Key('filter_a'),
                      label: 'BCG',
                      selected: selectedA,
                      onSelected: (val) => setState(() => selectedA = val),
                    ),
                    AppFilterChip(
                      key: const Key('filter_b'),
                      label: 'Polio',
                      selected: selectedB,
                      onSelected: (val) => setState(() => selectedB = val),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('BCG'), findsOneWidget);
      expect(find.text('Polio'), findsOneWidget);

      final sizeA = tester.getSize(find.byKey(const Key('filter_a')));
      expect(sizeA.width, greaterThanOrEqualTo(48));
      expect(sizeA.height, greaterThanOrEqualTo(48));

      await tester.tap(find.byKey(const Key('filter_a')));
      await tester.pumpAndSettle();

      expect(selectedA, isTrue);
      expect(selectedB, isTrue);
      expect(tester.takeException(), isNull);
    },
  );
}
