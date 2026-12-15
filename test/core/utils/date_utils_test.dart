import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/utils/date_utils.dart';
import 'package:my_app/l10n/app_localizations_en.dart';
import 'package:my_app/l10n/app_localizations_id.dart';

void main() {
  final l10nEn = AppLocalizationsEn();
  final l10nId = AppLocalizationsId();
  group('date_utils', () {
    test('toUtcMidnight converts local DateTime to UTC midnight DateTime', () {
      final localDate = DateTime(2026, 4, 15, 14, 30, 45);
      final utcMidnight = toUtcMidnight(localDate);

      expect(utcMidnight.isUtc, isTrue);
      expect(utcMidnight.year, equals(2026));
      expect(utcMidnight.month, equals(4));
      expect(utcMidnight.day, equals(15));
      expect(utcMidnight.hour, equals(0));
      expect(utcMidnight.minute, equals(0));
      expect(utcMidnight.second, equals(0));
      expect(utcMidnight.millisecond, equals(0));
      expect(utcMidnight.microsecond, equals(0));
    });

    test('toUtcMidnight preserves UTC DateTime components', () {
      final utcDate = DateTime.utc(2026, 12, 31, 23, 59, 59);
      final result = toUtcMidnight(utcDate);

      expect(result.isUtc, isTrue);
      expect(result.year, equals(2026));
      expect(result.month, equals(12));
      expect(result.day, equals(31));
      expect(result.hour, equals(0));
    });

    test('toUtcMidnightIsoString produces YYYY-MM-DDT00:00:00.000Z string', () {
      final localDate = DateTime(2026, 4, 15, 9, 30);
      final isoString = toUtcMidnightIsoString(localDate);

      expect(isoString, equals('2026-04-15T00:00:00.000Z'));
    });

    test('toUtcMidnightIsoString handles leap year and month boundaries', () {
      final leapDay = DateTime(2024, 2, 29, 18, 0);
      expect(
        toUtcMidnightIsoString(leapDay),
        equals('2024-02-29T00:00:00.000Z'),
      );
    });

    test('formatUtcDate localizes month names in en and id', () {
      final mayDate = DateTime.utc(2026, 5, 15);
      final augDate = DateTime.utc(2026, 8, 10);
      final octDate = DateTime.utc(2026, 10, 12);
      final decDate = DateTime.utc(2026, 12, 25);

      expect(formatUtcDate(mayDate, l10n: l10nEn), '15 May 2026');
      expect(formatUtcDate(mayDate, l10n: l10nId), '15 Mei 2026');
      expect(formatUtcDate(augDate, l10n: l10nEn), '10 Aug 2026');
      expect(formatUtcDate(augDate, l10n: l10nId), '10 Agu 2026');
      expect(formatUtcDate(octDate, l10n: l10nEn), '12 Oct 2026');
      expect(formatUtcDate(octDate, l10n: l10nId), '12 Okt 2026');
      expect(formatUtcDate(decDate, l10n: l10nEn), '25 Dec 2026');
      expect(formatUtcDate(decDate, l10n: l10nId), '25 Des 2026');
    });

    test('formatSessionTime formats range or single start time', () {
      expect(formatSessionTime('08:00', '11:30'), '08:00 - 11:30');
      expect(formatSessionTime('08:00', null), '08:00');
      expect(formatSessionTime('08:00', ''), '08:00');
    });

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
