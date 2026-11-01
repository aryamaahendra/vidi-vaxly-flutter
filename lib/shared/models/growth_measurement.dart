/// Anthropometric growth measurement taken during a visit (`V1GrowthMeasurementResponse`).
class GrowthMeasurement {
  const GrowthMeasurement({
    required this.id,
    required this.visitId,
    required this.weightKg,
    required this.heightCm,
    required this.createdAt,
    required this.updatedAt,
    this.headCircumferenceCm,
  });

  factory GrowthMeasurement.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'visitId': final String visitId,
        'weightKg': final num weightKg,
        'heightCm': final num heightCm,
        'createdAt': final String createdAtStr,
        'updatedAt': final String updatedAtStr,
      } =>
        GrowthMeasurement(
          id: id,
          visitId: visitId,
          weightKg: weightKg.toDouble(),
          heightCm: heightCm.toDouble(),
          createdAt: DateTime.parse(createdAtStr),
          updatedAt: DateTime.parse(updatedAtStr),
          headCircumferenceCm: json['headCircumferenceCm'] != null
              ? (json['headCircumferenceCm'] as num).toDouble()
              : null,
        ),
      _ => throw const FormatException('Failed to parse GrowthMeasurement'),
    };
  }

  /// Unique identifier of the growth measurement.
  final String id;

  /// Identifier of the enclosing visit encounter.
  final String visitId;

  /// Child weight in kilograms (kg).
  final double weightKg;

  /// Child height/length in centimeters (cm).
  final double heightCm;

  /// Child head circumference in centimeters (cm), if measured.
  final double? headCircumferenceCm;

  /// Timestamp when created.
  final DateTime createdAt;

  /// Timestamp when last modified.
  final DateTime updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'visitId': visitId,
    'weightKg': weightKg,
    'heightCm': heightCm,
    if (headCircumferenceCm != null) 'headCircumferenceCm': headCircumferenceCm,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };
}

/// Chronological growth point enriched with visit date and deltas
/// from the preceding visit measurement.
class GrowthMeasurementPoint {
  const GrowthMeasurementPoint({
    required this.measurement,
    required this.visitDate,
    required this.visitId,
    this.weightDeltaKg,
    this.heightDeltaCm,
    this.headCircumferenceDeltaCm,
    this.daysSincePrevious,
  });

  /// The underlying growth measurement record.
  final GrowthMeasurement measurement;

  /// Date when the encounter took place.
  final DateTime visitDate;

  /// Encounter ID.
  final String visitId;

  /// Change in weight (kg) compared to the preceding measurement:
  /// `current.weightKg - previous.weightKg`.
  /// Null if this is the first chronological measurement.
  final double? weightDeltaKg;

  /// Change in height (cm) compared to the preceding measurement:
  /// `current.heightCm - previous.heightCm`.
  /// Null if this is the first chronological measurement.
  final double? heightDeltaCm;

  /// Change in head circumference (cm) compared to previous measurement, if both present.
  final double? headCircumferenceDeltaCm;

  /// Number of days elapsed between previous measurement date and this measurement.
  final int? daysSincePrevious;
}
