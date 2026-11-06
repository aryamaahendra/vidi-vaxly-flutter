import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/utils/date_utils.dart';

void main() {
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

    test('toUtcMidnightIsoStringOrNull handles null and valid DateTime', () {
      expect(toUtcMidnightIsoStringOrNull(null), isNull);
      expect(
        toUtcMidnightIsoStringOrNull(DateTime(2026, 1, 1)),
        equals('2026-01-01T00:00:00.000Z'),
      );
    });
  });
}
