import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:aldol/shared/widgets/app_confirm_dialog.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  testWidgets(
    'AppConfirmDialog scrolls without overflow at 320x700 and 200% text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var cancelled = false;
      var confirmed = false;

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(2.0),
            ),
            child: FScaffold(
              child: AppConfirmDialog(
                title: 'Unsynced Records From Another Account',
                message: 'Another Staff account has 12 unsynced records in the Sync Outbox. Sign in as the original user to sync them, or discard them to continue as very.long.staff.email.address@puskesmas.example.go.id.',
                cancelLabel: 'Cancel',
                confirmLabel: 'Discard 12 & Continue',
                confirmKey: const Key('confirm_btn'),
                cancelKey: const Key('cancel_btn'),
                isDestructive: true,
                errorMessage: 'Could not clear local data. Try again.',
                onCancel: () => cancelled = true,
                onConfirm: () => confirmed = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(SingleChildScrollView), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('cancel_btn')));
      await tester.tap(find.byKey(const Key('cancel_btn')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(cancelled, isTrue);

      await tester.ensureVisible(find.byKey(const Key('confirm_btn')));
      await tester.tap(find.byKey(const Key('confirm_btn')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(confirmed, isTrue);
    },
  );

  testWidgets('AppConfirmDialog disables actions when busy', (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      ForuiTestWrapper(
        child: FScaffold(
          child: AppConfirmDialog(
            title: 'Unsynced Records',
            message: 'Please wait while local data is cleared.',
            cancelLabel: 'Cancel',
            confirmLabel: 'Discard & Sign Out',
            confirmKey: const Key('confirm_btn'),
            cancelKey: const Key('cancel_btn'),
            isBusy: true,
            isDestructive: true,
            onCancel: () => tapped = true,
            onConfirm: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('confirm_btn')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('cancel_btn')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tapped, isFalse);
    expect(find.byType(FCircularProgress), findsOneWidget);
  });
}
