import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/widgets/app_segmented_control.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('AppSegmentedControl', () {
    testWidgets(
      'renders mutually exclusive options, updates selection on tap, and meets 48px min height on 400px width',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        var selected = 'all';

        await tester.pumpWidget(
          ForuiTestWrapper(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return AppSegmentedControl<String>(
                      key: const Key('segmented_control'),
                      selected: selected,
                      options: const [
                        AppSegmentOption(value: 'all', label: 'All'),
                        AppSegmentOption(value: 'due', label: 'Due'),
                        AppSegmentOption(value: 'overdue', label: 'Overdue'),
                      ],
                      onChanged: (val) => setState(() => selected = val),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        expect(find.text('All'), findsOneWidget);
        expect(find.text('Due'), findsOneWidget);
        expect(find.text('Overdue'), findsOneWidget);

        final controlSize = tester.getSize(
          find.byKey(const Key('segmented_control')),
        );
        expect(controlSize.height, greaterThanOrEqualTo(48));

        await tester.tap(find.text('Overdue'));
        await tester.pumpAndSettle();

        expect(selected, equals('overdue'));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
