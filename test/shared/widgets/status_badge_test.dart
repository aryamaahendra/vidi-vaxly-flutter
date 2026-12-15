import 'package:flutter/widgets.dart';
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

    testWidgets('localizes coded statuses in Bahasa Indonesia (id)', (
      tester,
    ) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          child: Column(
            children: [
              StatusBadge.fromStatus('up_to_date'),
              StatusBadge.fromStatus('overdue'),
              StatusBadge.fromStatus('COMMITTED'),
              StatusBadge.fromStatus('UNCOMMITTED'),
              StatusBadge.fromStatus('STAFF'),
              StatusBadge.fromStatus('TODAY'),
              StatusBadge.fromStatus('SERVED'),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sesuai Jadwal'), findsOneWidget);
      expect(find.text('Terlambat'), findsOneWidget);
      expect(find.text('TERCATAT'), findsOneWidget);
      expect(find.text('BELUM FINAL'), findsOneWidget);
      expect(find.text('STAF'), findsOneWidget);
      expect(find.text('Hari Ini'), findsOneWidget);
      expect(find.text('Terlayani'), findsOneWidget);
    });
  });
}
