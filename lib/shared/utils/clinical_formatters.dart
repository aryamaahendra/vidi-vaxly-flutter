import '../../l10n/app_localizations.dart';

/// Formats a child's age from [dateOfBirth] using localized units.
///
/// When [compact] is true (default), renders short units (e.g. `5 mo` / `5 bln`,
/// `1 yr 3 mo` / `1 thn 3 bln`). When false, renders full words (e.g. `5 months` /
/// `5 bulan`, `1 year 3 months` / `1 tahun 3 bulan`).
String formatChildAge(
  DateTime dateOfBirth, {
  DateTime? now,
  AppLocalizations? l10n,
  bool compact = true,
}) {
  final ref = now ?? DateTime.now();
  int months =
      (ref.year - dateOfBirth.year) * 12 + ref.month - dateOfBirth.month;
  if (ref.day < dateOfBirth.day) months--;
  if (months < 0) months = 0;

  final years = months ~/ 12;
  final remainingMonths = months % 12;

  if (compact) {
    if (years == 0) {
      return l10n?.ageMonthsShort(remainingMonths) ?? '$remainingMonths mo';
    }
    if (remainingMonths == 0) {
      return l10n?.ageYearsShort(years) ?? '$years yr';
    }
    return l10n?.ageYearsMonthsShort(years, remainingMonths) ??
        '$years yr $remainingMonths mo';
  }

  if (years == 0) {
    return l10n?.ageMonthsFull(remainingMonths) ??
        (remainingMonths == 1 ? '1 month' : '$remainingMonths months');
  }
  final yearsLabel =
      l10n?.ageYearsFull(years) ?? (years == 1 ? '1 year' : '$years years');
  if (remainingMonths == 0) {
    return yearsLabel;
  }
  final monthsLabel =
      l10n?.ageMonthsFull(remainingMonths) ??
      (remainingMonths == 1 ? '1 month' : '$remainingMonths months');
  return l10n?.ageYearsMonthsFull(yearsLabel, monthsLabel) ??
      '$yearsLabel $monthsLabel';
}

/// Formats an overdue duration in days (e.g. `25d overdue` / `25h terlambat`).
String formatOverdueDuration(int days, {AppLocalizations? l10n}) {
  return l10n?.overdueDaysDuration(days) ?? '${days}d overdue';
}

/// Formats a compact overdue days count (e.g. `14d` / `14h`).
String formatOverdueDaysShort(int days, {AppLocalizations? l10n}) {
  return l10n?.overdueDaysShort(days) ?? '${days}d';
}

/// Formats weight in kilograms using dot decimal and universal `kg` unit.
String formatWeightKg(double weightKg) => '$weightKg kg';

/// Formats length/height/head circumference in centimeters using dot decimal and universal `cm` unit.
String formatLengthCm(double valueCm) => '$valueCm cm';
