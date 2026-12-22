import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';

import 'package:aldol/shared/widgets/app_alert_banner.dart';
import 'package:remixicon/remixicon.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('AppAlertBanner', () {
    testWidgets('renders warning tone with Remix alert icon', (tester) async {
      await tester.pumpWidget(
        const ForuiTestWrapper(
          child: AppAlertBanner(
            title: 'Warning Title',
            message: 'Check cold chain temperature',
            tone: AppAlertTone.warning,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Warning Title'), findsOneWidget);
      expect(find.text('Check cold chain temperature'), findsOneWidget);
      expect(find.byIcon(RemixIcons.alert_line), findsOneWidget);
    });

    testWidgets(
      'renders danger tone with Remix error warning icon and action',
      (tester) async {
        await tester.pumpWidget(
          ForuiTestWrapper(
            child: AppAlertBanner(
              message: 'Overdue doses require follow-up',
              tone: AppAlertTone.danger,
              action: FButton(onPress: () {}, child: const Text('Review')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Overdue doses require follow-up'), findsOneWidget);
        expect(find.byIcon(RemixIcons.error_warning_line), findsOneWidget);
        expect(find.text('Review'), findsOneWidget);
      },
    );
  });
}
