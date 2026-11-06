/// Shared calendar-date normalization utilities.
///
/// OpenAPI v1.1.0 requires calendar dates to be represented as UTC midnight ISO-8601
/// timestamps (`YYYY-MM-DDT00:00:00.000Z`). Normalizing year, month, and day to UTC midnight
/// prevents local timezone shifts (e.g. -1 calendar day in negative offsets).
library;

/// Converts any [date] (local or UTC) into a UTC [DateTime] anchored at midnight (00:00:00.000Z).
DateTime toUtcMidnight(DateTime date) {
  return DateTime.utc(date.year, date.month, date.day);
}

/// Normalizes any [date] to a UTC midnight ISO-8601 string (`YYYY-MM-DDT00:00:00.000Z`).
String toUtcMidnightIsoString(DateTime date) {
  return toUtcMidnight(date).toIso8601String();
}

/// Normalizes [date] to a UTC midnight ISO-8601 string, or returns null if [date] is null.
String? toUtcMidnightIsoStringOrNull(DateTime? date) {
  if (date == null) return null;
  return toUtcMidnightIsoString(date);
}
