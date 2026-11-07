import 'package:flutter/foundation.dart';

/// Preparation summary for a specific vaccine in a session.
@immutable
class ScheduleVaccineSummary {
  const ScheduleVaccineSummary({
    required this.vaccineId,
    required this.vaccineName,
    required this.totalSuggestedDoses,
    required this.pendingDoses,
    required this.administeredDoses,
  });

  factory ScheduleVaccineSummary.fromJson(Map<String, dynamic> json) {
    return ScheduleVaccineSummary(
      vaccineId: json['vaccineId'] as String? ?? '',
      vaccineName: json['vaccineName'] as String? ?? '',
      totalSuggestedDoses: json['totalSuggestedDoses'] as int? ?? 0,
      pendingDoses: json['pendingDoses'] as int? ?? 0,
      administeredDoses: json['administeredDoses'] as int? ?? 0,
    );
  }

  final String vaccineId;
  final String vaccineName;
  final int totalSuggestedDoses;
  final int pendingDoses;
  final int administeredDoses;
}
