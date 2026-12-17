import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/l10n/app_localizations.dart';
import 'package:my_app/shared/utils/clinical_formatters.dart';

void main() {
  final l10nEn = lookupAppLocalizations(const Locale('en'));
  final l10nId = lookupAppLocalizations(const Locale('id'));

  group('clinical_formatters', () {
    test('formatChildAge localizes compact and full units in en and id', () {
      final now = DateTime(2026, 6, 15);

      // 5 months
      final fiveMonthsDob = DateTime(2026, 1, 10);
      expect(formatChildAge(fiveMonthsDob, now: now, l10n: l10nEn), '5 mo');
      expect(formatChildAge(fiveMonthsDob, now: now, l10n: l10nId), '5 bln');
      expect(
        formatChildAge(fiveMonthsDob, now: now, l10n: l10nEn, compact: false),
        '5 months',
      );
      expect(
        formatChildAge(fiveMonthsDob, now: now, l10n: l10nId, compact: false),
        '5 bulan',
      );

      // 2 years exact
      final twoYearsDob = DateTime(2024, 6, 10);
      expect(formatChildAge(twoYearsDob, now: now, l10n: l10nEn), '2 yr');
      expect(formatChildAge(twoYearsDob, now: now, l10n: l10nId), '2 thn');

      // 1 year 3 months
      final oneYearThreeMonthsDob = DateTime(2025, 3, 1);
      expect(
        formatChildAge(oneYearThreeMonthsDob, now: now, l10n: l10nEn),
        '1 yr 3 mo',
      );
      expect(
        formatChildAge(oneYearThreeMonthsDob, now: now, l10n: l10nId),
        '1 thn 3 bln',
      );
      expect(
        formatChildAge(
          oneYearThreeMonthsDob,
          now: now,
          l10n: l10nEn,
          compact: false,
        ),
        '1 year 3 months',
      );
      expect(
        formatChildAge(
          oneYearThreeMonthsDob,
          now: now,
          l10n: l10nId,
          compact: false,
        ),
        '1 tahun 3 bulan',
      );
    });

    test('formatOverdueDuration and formatOverdueDaysShort localize units', () {
      expect(formatOverdueDuration(25, l10n: l10nEn), '25d overdue');
      expect(formatOverdueDuration(25, l10n: l10nId), '25h terlambat');
      expect(formatOverdueDaysShort(14, l10n: l10nEn), '14d');
      expect(formatOverdueDaysShort(14, l10n: l10nId), '14h');
    });

    test('clinical measurements keep dot decimals and universal kg/cm', () {
      expect(formatWeightKg(8.5), '8.5 kg');
      expect(formatLengthCm(72.4), '72.4 cm');
    });
  });
}
