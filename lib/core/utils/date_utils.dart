/// Shared calendar-date normalization and localized display formatting utilities.
///
/// OpenAPI v1.1.0 requires calendar dates to be represented as UTC midnight ISO-8601
/// timestamps (`YYYY-MM-DDT00:00:00.000Z`). Normalizing year, month, and day to UTC midnight
/// prevents local timezone shifts (e.g. -1 calendar day in negative offsets).
library;

import '../../l10n/app_localizations.dart';
import '../../l10n/app_localizations_en.dart';

/// Converts any [date] (local or UTC) into a UTC [DateTime] anchored at midnight (00:00:00.000Z).
DateTime toUtcMidnight(DateTime date) {
  return DateTime.utc(date.year, date.month, date.day);
}

/// Normalizes any [date] to a UTC midnight ISO-8601 string (`YYYY-MM-DDT00:00:00.000Z`).
String toUtcMidnightIsoString(DateTime date) {
  return toUtcMidnight(date).toIso8601String();
}

List<String> _shortMonths(AppLocalizations l10n) => [
  l10n.dateMonthJanShort,
  l10n.dateMonthFebShort,
  l10n.dateMonthMarShort,
  l10n.dateMonthAprShort,
  l10n.dateMonthMayShort,
  l10n.dateMonthJunShort,
  l10n.dateMonthJulShort,
  l10n.dateMonthAugShort,
  l10n.dateMonthSepShort,
  l10n.dateMonthOctShort,
  l10n.dateMonthNovShort,
  l10n.dateMonthDecShort,
];

/// Formats UTC [date] as "D Mmm YYYY" (e.g. "15 May 2026" / "15 Mei 2026")
/// avoiding timezone day-shift.
String formatUtcDate(DateTime date, {AppLocalizations? l10n}) {
  final utc = date.toUtc();
  l10n ??= AppLocalizationsEn();
  final months = _shortMonths(l10n);
  return '${utc.day} ${months[utc.month - 1]} ${utc.year}';
}

/// Formats [dateTime] in local time as `HH:mm` when it falls on the same local
/// calendar day as [now], `D Mmm, HH:mm` earlier in the same year, or
/// `D Mmm YYYY, HH:mm` in a different year.
String formatRelativeTimestamp(
  DateTime dateTime, {
  AppLocalizations? l10n,
  DateTime? now,
}) {
  final local = dateTime.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  final isToday =
      local.year == reference.year &&
      local.month == reference.month &&
      local.day == reference.day;
  if (isToday) return '$hh:$mm';

  l10n ??= AppLocalizationsEn();
  final months = _shortMonths(l10n);
  final datePart = local.year == reference.year
      ? '${local.day} ${months[local.month - 1]}'
      : '${local.day} ${months[local.month - 1]} ${local.year}';
  return '$datePart, $hh:$mm';
}

/// Formats a session time range (e.g. "08:00 – 11:30" or "08:00").
String formatSessionTime(String startTime, String? endTime) {
  if (endTime != null && endTime.isNotEmpty) {
    return '$startTime – $endTime';
  }
  return startTime;
}
