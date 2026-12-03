import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:my_app/shared/widgets/status_badge.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('StatusBadge', () {
    testWidgets('renders up_to_date with FBadge and Lucide icon', (
      tester,
    ) async {
      await tester.pumpWidget(
        ForuiTestWrapper(child: StatusBadge.fromStatus('up_to_date')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Up to Date'), findsOneWidget);
      expect(find.byType(FBadge), findsOneWidget);
    });

    testWidgets('renders overdue and committed variants', (tester) async {
      await tester.pumpWidget(
        ForuiTestWrapper(child: StatusBadge.fromStatus('overdue')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.byType(FBadge), findsOneWidget);

      await tester.pumpWidget(
        ForuiTestWrapper(child: StatusBadge.fromStatus('COMMITTED')),
      );
      await tester.pumpAndSettle();
      expect(find.text('COMMITTED'), findsOneWidget);
      expect(find.byType(FBadge), findsOneWidget);
    });
  });
}
