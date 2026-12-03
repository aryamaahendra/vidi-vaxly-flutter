import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:my_app/shared/widgets/app_hero_card.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('AppHeroCard', () {
    testWidgets('renders child inside Forui FCard', (tester) async {
      await tester.pumpWidget(
        const ForuiTestWrapper(child: AppHeroCard(child: Text('Hero Content'))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hero Content'), findsOneWidget);
      expect(find.byType(FCard), findsOneWidget);
      final paddingWidget = tester.widget<Padding>(
        find
            .ancestor(
              of: find.text('Hero Content'),
              matching: find.byType(Padding),
            )
            .first,
      );
      expect(paddingWidget.padding, const EdgeInsets.all(20));
    });
  });
}
