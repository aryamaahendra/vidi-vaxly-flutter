import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/l10n/error_localizer.dart';
import 'package:my_app/core/l10n/l10n_extensions.dart';
import 'package:my_app/shared/widgets/ambiguous_write_timeout_dialog.dart';
import 'package:my_app/shared/widgets/app_alert_banner.dart';
import 'package:my_app/shared/widgets/app_date_picker_field.dart';
import 'package:my_app/shared/widgets/roster_pagination_controls.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  group('RosterPaginationControls localization', () {
    testWidgets('renders localized per-page label in en and id', (
      tester,
    ) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('en'),
          child: RosterPaginationControls(
            currentPage: 1,
            totalPages: 3,
            totalItems: 24,
            pageSize: 10,
            onPageSelected: (_) {},
            onPageSizeChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('10 / page'), findsOneWidget);

      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          child: RosterPaginationControls(
            currentPage: 1,
            totalPages: 3,
            totalItems: 24,
            pageSize: 10,
            onPageSelected: (_) {},
            onPageSizeChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('10 / hal'), findsOneWidget);
    });
  });

  group('AmbiguousWriteTimeoutDialog localization', () {
    testWidgets('renders localized title and buttons in id', (tester) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          child: Builder(
            builder: (context) => FButton(
              onPress: () => showAmbiguousWriteTimeoutDialog(
                context,
                onSaveToOutbox: () {},
                onRetry: () {},
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Koneksi Terputus'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Simpan ke Antrean Sinkronisasi'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
    });
  });

  group('AppAlertBanner with error localizer', () {
    testWidgets(
      'renders localized error in id without leaking raw backend message',
      (tester) async {
        const err = AppException(
          'RAW_INTERNAL_TRACE_XYZ',
          code: AppErrorCode.networkError,
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            child: Builder(
              builder: (context) => AppAlertBanner(
                message: localizeError(err, context.l10n),
                tone: AppAlertTone.danger,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('RAW_INTERNAL_TRACE_XYZ'), findsNothing);
      },
    );
  });

  group('AppDatePickerField localization', () {
    testWidgets('renders localized clear action in id', (tester) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          child: AppDatePickerField(
            value: DateTime(2025, 5, 10),
            onChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hapus tanggal'), findsOneWidget);
    });
  });
}
