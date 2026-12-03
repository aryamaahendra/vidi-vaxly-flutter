import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/widgets/app_choice_chip.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  testWidgets(
    'AppChoiceChip renders label, supports single-select, and meets 48x48 touch target on 400px width',
    (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String selected = 'male';

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: StatefulBuilder(
            builder: (context, setState) {
              return Center(
                child: Wrap(
                  spacing: 8,
                  children: [
                    AppChoiceChip(
                      key: const Key('choice_male'),
                      label: 'Male',
                      selected: selected == 'male',
                      onSelected: () => setState(() => selected = 'male'),
                    ),
                    AppChoiceChip(
                      key: const Key('choice_female'),
                      label: 'Female',
                      selected: selected == 'female',
                      onSelected: () => setState(() => selected = 'female'),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('Male'), findsOneWidget);
      expect(find.text('Female'), findsOneWidget);

      final sizeFemale = tester.getSize(find.byKey(const Key('choice_female')));
      expect(sizeFemale.width, greaterThanOrEqualTo(48));
      expect(sizeFemale.height, greaterThanOrEqualTo(48));

      await tester.tap(find.byKey(const Key('choice_female')));
      await tester.pumpAndSettle();

      expect(selected, equals('female'));
      expect(tester.takeException(), isNull);
    },
  );
}
