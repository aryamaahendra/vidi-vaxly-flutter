import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:my_app/shared/widgets/initials_avatar.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('InitialsAvatar', () {
    testWidgets('renders initials inside Forui FAvatar', (tester) async {
      await tester.pumpWidget(
        const ForuiTestWrapper(child: InitialsAvatar(name: 'Budi Santoso')),
      );
      await tester.pumpAndSettle();

      expect(find.text('BS'), findsOneWidget);
      expect(find.byType(FAvatar), findsOneWidget);
    });

    testWidgets('renders rounded-square avatar when borderRadius is set', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ForuiTestWrapper(
          child: InitialsAvatar(name: 'Budi Santoso', borderRadius: 15),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BS'), findsOneWidget);
      expect(find.byType(FAvatar), findsNothing);
    });
  });
}
