import '../../core/utils/date_utils.dart';
import 'create_visit_request.dart';

/// Request body for `PATCH /api/v1/visits/{id}` (`V1UpdateVisitRequest`).
///
/// Supports partial updates to uncommitted draft visits.
/// Nullable fields like [growthMeasurement] and [temperature] can be cleared
/// by passing explicit nulls when using flags or nullable properties.
class UpdateVisitRequest {
  const UpdateVisitRequest({
    this.visitDate,
    this.temperature,
    this.clearTemperature = false,
    this.immunizations,
    this.growthMeasurement,
    this.clearGrowthMeasurement = false,
    this.kipiReports,
  });

  /// Nullable visit fields that can be explicitly cleared with JSON `null`.
  static const clearableFields = {'temperature', 'growthMeasurement'};

  factory UpdateVisitRequest.fromJson(Map<String, dynamic> json) {
    return UpdateVisitRequest(
      visitDate: json['visitDate'] != null
          ? DateTime.parse(json['visitDate'] as String)
          : null,
      temperature: json.containsKey('temperature')
          ? (json['temperature'] != null
                ? (json['temperature'] as num).toDouble()
                : null)
          : null,
      clearTemperature:
          json.containsKey('temperature') && json['temperature'] == null,
      immunizations: json['immunizations'] != null
          ? (json['immunizations'] as List<dynamic>)
                .map(
                  (e) => CreateImmunizationRecordInput.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
      growthMeasurement: json['growthMeasurement'] is Map<String, dynamic>
          ? CreateGrowthMeasurementRecordInput.fromJson(
              json['growthMeasurement'] as Map<String, dynamic>,
            )
          : null,
      clearGrowthMeasurement:
          json.containsKey('growthMeasurement') &&
          json['growthMeasurement'] == null,
      kipiReports: json['kipiReports'] != null
          ? (json['kipiReports'] as List<dynamic>)
                .map(
                  (e) => CreateKipiReportRecordInput.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList()
          : null,
    );
  }

  /// Updated visit date/time.
  final DateTime? visitDate;

  /// Updated temperature in Celsius.
  final double? temperature;

  /// If true, explicitly sends `null` to clear the recorded temperature.
  final bool clearTemperature;

  /// Replacement list of administered immunizations.
  final List<CreateImmunizationRecordInput>? immunizations;

  /// Replacement growth measurement.
  final CreateGrowthMeasurementRecordInput? growthMeasurement;

  /// If true, explicitly sends `null` to clear the growth measurement.
  final bool clearGrowthMeasurement;

  /// Replacement list of KIPI reports.
  final List<CreateKipiReportRecordInput>? kipiReports;

  Map<String, dynamic> toJson() => {
    if (visitDate != null) 'visitDate': toUtcMidnightIsoString(visitDate!),
    if (clearTemperature)
      'temperature': null
    else if (temperature != null)
      'temperature': temperature,
    if (immunizations != null)
      'immunizations': immunizations!.map((e) => e.toJson()).toList(),
    if (clearGrowthMeasurement)
      'growthMeasurement': null
    else if (growthMeasurement != null)
      'growthMeasurement': growthMeasurement!.toJson(),
    if (kipiReports != null)
      'kipiReports': kipiReports!.map((e) => e.toJson()).toList(),
  };
}
