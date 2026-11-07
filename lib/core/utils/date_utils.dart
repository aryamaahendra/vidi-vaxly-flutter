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

/// Formats UTC [date] as "D Mmm YYYY" (e.g. "15 Jun 2026") avoiding timezone day-shift.
String formatUtcDate(DateTime date) {
  final utc = date.toUtc();
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${utc.day} ${months[utc.month - 1]} ${utc.year}';
}

/// Formats a session time range (e.g. "08:00 - 11:30" or "08:00").
String formatSessionTime(String startTime, String? endTime) {
  if (endTime != null && endTime.isNotEmpty) {
    return '$startTime - $endTime';
  }
  return startTime;
}
