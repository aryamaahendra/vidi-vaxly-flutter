/// Overall immunization status category for a child.
enum ChildOverallStatus {
  upToDate,
  overdue,
  completeForAge;

  static ChildOverallStatus fromString(String value) {
    return switch (value.trim().toLowerCase()) {
      'up_to_date' || 'uptodate' => ChildOverallStatus.upToDate,
      'overdue' => ChildOverallStatus.overdue,
      'complete_for_age' || 'complete' => ChildOverallStatus.completeForAge,
      _ => throw FormatException('Unknown ChildOverallStatus: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      ChildOverallStatus.upToDate => 'up_to_date',
      ChildOverallStatus.overdue => 'overdue',
      ChildOverallStatus.completeForAge => 'complete_for_age',
    };
  }
}

/// Evaluation status for an individual vaccine dose.
enum DoseStatus {
  administered,
  notYetDue,
  overdue,
  administeredOffSchedule;

  static DoseStatus fromString(String value) {
    return switch (value.trim().toLowerCase()) {
      'administered' => DoseStatus.administered,
      'not_yet_due' => DoseStatus.notYetDue,
      'overdue' => DoseStatus.overdue,
      'administered_off_schedule' => DoseStatus.administeredOffSchedule,
      _ => throw FormatException('Unknown DoseStatus: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      DoseStatus.administered => 'administered',
      DoseStatus.notYetDue => 'not_yet_due',
      DoseStatus.overdue => 'overdue',
      DoseStatus.administeredOffSchedule => 'administered_off_schedule',
    };
  }
}

/// Evaluation result for a specific numbered dose within a vaccine schedule.
class DoseStatusResult {
  const DoseStatusResult({
    required this.vaccineId,
    required this.vaccineName,
    required this.doseNumber,
    required this.status,
    required this.recommendedAgeMonths,
    required this.dueDate,
    this.administeredDate,
  });

  factory DoseStatusResult.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'vaccineId': final String vaccineId,
        'vaccineName': final String vaccineName,
        'doseNumber': final num doseNumber,
        'status': final String status,
        'recommendedAgeMonths': final num recommendedAgeMonths,
        'dueDate': final String dueDate,
      } =>
        DoseStatusResult(
          vaccineId: vaccineId,
          vaccineName: vaccineName,
          doseNumber: doseNumber.toInt(),
          status: DoseStatus.fromString(status),
          recommendedAgeMonths: recommendedAgeMonths.toInt(),
          dueDate: DateTime.parse(dueDate),
          administeredDate: json['administeredDate'] != null
              ? DateTime.tryParse(json['administeredDate'] as String)
              : null,
        ),
      _ => throw const FormatException('Failed to parse DoseStatusResult'),
    };
  }

  /// Identifier of the vaccine.
  final String vaccineId;

  /// Display name of the vaccine.
  final String vaccineName;

  /// Ordinal dose number in series.
  final int doseNumber;

  /// Calculated evaluation status.
  final DoseStatus status;

  /// Target recommended age in months.
  final int recommendedAgeMonths;

  /// Calculated calendar due date for this dose.
  final DateTime dueDate;

  /// Timestamp when dose was administered, if completed.
  final DateTime? administeredDate;

  Map<String, dynamic> toJson() => {
    'vaccineId': vaccineId,
    'vaccineName': vaccineName,
    'doseNumber': doseNumber,
    'status': status.toWire(),
    'recommendedAgeMonths': recommendedAgeMonths,
    'dueDate': dueDate.toIso8601String(),
    if (administeredDate != null)
      'administeredDate': administeredDate!.toIso8601String(),
  };
}

/// Overall series completion metrics across all recommended vaccines.
class SeriesCompletion {
  const SeriesCompletion({
    required this.isComplete,
    required this.totalSeries,
    required this.completedSeries,
  });

  factory SeriesCompletion.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'isComplete': final bool isComplete,
        'totalSeries': final num totalSeries,
        'completedSeries': final num completedSeries,
      } =>
        SeriesCompletion(
          isComplete: isComplete,
          totalSeries: totalSeries.toInt(),
          completedSeries: completedSeries.toInt(),
        ),
      _ => throw const FormatException('Failed to parse SeriesCompletion'),
    };
  }

  /// Whether all recommended vaccine series have been completed.
  final bool isComplete;

  /// Total count of scheduled vaccine series.
  final int totalSeries;

  /// Number of vaccine series that have been fully completed.
  final int completedSeries;

  Map<String, dynamic> toJson() => {
    'isComplete': isComplete,
    'totalSeries': totalSeries,
    'completedSeries': completedSeries,
  };
}

/// Calculated status summary and dose schedule for a single vaccine product.
class VaccineStatusResult {
  const VaccineStatusResult({
    required this.vaccineId,
    required this.vaccineName,
    required this.totalDoses,
    required this.administeredDoses,
    required this.isComplete,
    this.doses = const [],
  });

  factory VaccineStatusResult.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'vaccineId': final String vaccineId,
        'vaccineName': final String vaccineName,
        'totalDoses': final num totalDoses,
        'administeredDoses': final num administeredDoses,
        'isComplete': final bool isComplete,
      } =>
        VaccineStatusResult(
          vaccineId: vaccineId,
          vaccineName: vaccineName,
          totalDoses: totalDoses.toInt(),
          administeredDoses: administeredDoses.toInt(),
          isComplete: isComplete,
          doses:
              (json['doses'] as List<dynamic>?)
                  ?.map(
                    (d) => DoseStatusResult.fromJson(d as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
        ),
      _ => throw const FormatException('Failed to parse VaccineStatusResult'),
    };
  }

  /// Identifier of the vaccine.
  final String vaccineId;

  /// Display name of the vaccine.
  final String vaccineName;

  /// Total number of doses required for this vaccine series.
  final int totalDoses;

  /// Number of doses administered so far.
  final int administeredDoses;

  /// Whether all doses for this vaccine series have been administered.
  final bool isComplete;

  /// Status of each dose in the series.
  final List<DoseStatusResult> doses;

  Map<String, dynamic> toJson() => {
    'vaccineId': vaccineId,
    'vaccineName': vaccineName,
    'totalDoses': totalDoses,
    'administeredDoses': administeredDoses,
    'isComplete': isComplete,
    'doses': doses.map((d) => d.toJson()).toList(),
  };
}

/// Live on-demand child immunization evaluation returned by `GET /api/v1/immunizations/status/{childId}`.
class ImmunizationStatus {
  const ImmunizationStatus({
    required this.childId,
    required this.childOverallStatus,
    this.vaccines = const [],
    this.overdueDoses = const [],
    this.nextDueDoses = const [],
    this.seriesCompletion,
  });

  factory ImmunizationStatus.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'childId': final String childId,
        'childOverallStatus': final String childOverallStatus,
      } =>
        ImmunizationStatus(
          childId: childId,
          childOverallStatus: ChildOverallStatus.fromString(childOverallStatus),
          vaccines:
              (json['vaccines'] as List<dynamic>?)
                  ?.map(
                    (v) =>
                        VaccineStatusResult.fromJson(v as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          overdueDoses:
              (json['overdueDoses'] as List<dynamic>?)
                  ?.map(
                    (d) => DoseStatusResult.fromJson(d as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          nextDueDoses:
              (json['nextDueDoses'] as List<dynamic>?)
                  ?.map(
                    (d) => DoseStatusResult.fromJson(d as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          seriesCompletion: json['seriesCompletion'] is Map<String, dynamic>
              ? SeriesCompletion.fromJson(
                  json['seriesCompletion'] as Map<String, dynamic>,
                )
              : null,
        ),
      _ => throw const FormatException('Failed to parse ImmunizationStatus'),
    };
  }

  /// Identifier of the child evaluated.
  final String childId;

  /// Overall clinical status category (`up_to_date`, `overdue`, `complete_for_age`).
  final ChildOverallStatus childOverallStatus;

  /// Per-vaccine series breakdown.
  final List<VaccineStatusResult> vaccines;

  /// Highlighted list of doses that are currently overdue.
  final List<DoseStatusResult> overdueDoses;

  /// Doses that are next due for administration.
  final List<DoseStatusResult> nextDueDoses;

  /// Summary of series completion progress across all vaccines.
  final SeriesCompletion? seriesCompletion;

  Map<String, dynamic> toJson() => {
    'childId': childId,
    'childOverallStatus': childOverallStatus.toWire(),
    'vaccines': vaccines.map((v) => v.toJson()).toList(),
    'overdueDoses': overdueDoses.map((d) => d.toJson()).toList(),
    'nextDueDoses': nextDueDoses.map((d) => d.toJson()).toList(),
    if (seriesCompletion != null)
      'seriesCompletion': seriesCompletion!.toJson(),
  };
}
