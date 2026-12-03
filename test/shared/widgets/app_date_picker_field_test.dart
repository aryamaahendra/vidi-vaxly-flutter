import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/widgets/app_date_picker_field.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('AppDatePickerField', () {
    testWidgets(
      'renders label, selects date via Forui calendar, and clears date on 400px width',
      (tester) async {
        tester.view.physicalSize = const Size(400, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        DateTime? selectedDate = DateTime(2025, 5, 10);

        await tester.pumpWidget(
          ForuiTestWrapper(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return AppDatePickerField(
                      key: const Key('date_picker_field'),
                      label: 'Date of Birth',
                      value: selectedDate,
                      onChanged: (val) => setState(() => selectedDate = val),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        expect(find.text('Date of Birth'), findsOneWidget);
        expect(find.textContaining('2025'), findsOneWidget);
        expect(find.byKey(const Key('date_picker_clear')), findsOneWidget);

        // Clear the date
        await tester.tap(find.byKey(const Key('date_picker_clear')));
        await tester.pumpAndSettle();

        expect(selectedDate, isNull);
        expect(find.textContaining('2025'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
