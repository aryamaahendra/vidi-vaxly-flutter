import '../../core/utils/date_utils.dart';

/// Sub-record payload for administering a vaccine dose in a visit encounter.
class CreateImmunizationRecordInput {
  const CreateImmunizationRecordInput({
    required this.vaccineId,
    required this.doseNumber,
    this.vaccineDoseScheduleId,
    this.lotBatch,
    this.clientId,
  });

  factory CreateImmunizationRecordInput.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'vaccineId': final String vaccineId,
        'doseNumber': final int doseNumber,
      } =>
        CreateImmunizationRecordInput(
          vaccineId: vaccineId,
          doseNumber: doseNumber,
          vaccineDoseScheduleId: json['vaccineDoseScheduleId'] as String?,
          lotBatch: json['lotBatch'] as String?,
          clientId: json['clientId'] as String?,
        ),
      _ => throw const FormatException(
        'Failed to parse CreateImmunizationRecordInput',
      ),
    };
  }

  final String vaccineId;
  final int doseNumber;
  final String? vaccineDoseScheduleId;
  final String? lotBatch;
  final String? clientId;

  Map<String, dynamic> toJson() => {
    'vaccineId': vaccineId,
    'doseNumber': doseNumber,
    if (vaccineDoseScheduleId != null)
      'vaccineDoseScheduleId': vaccineDoseScheduleId,
    if (lotBatch != null) 'lotBatch': lotBatch,
    if (clientId != null) 'clientId': clientId,
  };
}

/// Sub-record payload for taking growth measurements in a visit encounter.
class CreateGrowthMeasurementRecordInput {
  const CreateGrowthMeasurementRecordInput({
    required this.weightKg,
    required this.heightCm,
    this.headCircumferenceCm,
  });

  factory CreateGrowthMeasurementRecordInput.fromJson(
    Map<String, dynamic> json,
  ) {
    return switch (json) {
      {'weightKg': final num weightKg, 'heightCm': final num heightCm} =>
        CreateGrowthMeasurementRecordInput(
          weightKg: weightKg.toDouble(),
          heightCm: heightCm.toDouble(),
          headCircumferenceCm: json['headCircumferenceCm'] != null
              ? (json['headCircumferenceCm'] as num).toDouble()
              : null,
        ),
      _ => throw const FormatException(
        'Failed to parse CreateGrowthMeasurementRecordInput',
      ),
    };
  }

  final double weightKg;
  final double heightCm;
  final double? headCircumferenceCm;

  Map<String, dynamic> toJson() => {
    'weightKg': weightKg,
    'heightCm': heightCm,
    if (headCircumferenceCm != null) 'headCircumferenceCm': headCircumferenceCm,
  };
}

/// Sub-record payload for reporting a KIPI adverse event in a visit encounter.
class CreateKipiReportRecordInput {
  const CreateKipiReportRecordInput({
    required this.reactionTypeId,
    this.immunizationRecordId = '',
    this.immunizationClientId,
    this.notes,
  });

  factory CreateKipiReportRecordInput.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'reactionTypeId': final String reactionTypeId} =>
        CreateKipiReportRecordInput(
          reactionTypeId: reactionTypeId,
          immunizationRecordId: json['immunizationRecordId'] as String? ?? '',
          immunizationClientId: json['immunizationClientId'] as String?,
          notes: json['notes'] as String?,
        ),
      _ => throw const FormatException(
        'Failed to parse CreateKipiReportRecordInput',
      ),
    };
  }

  final String reactionTypeId;
  final String immunizationRecordId;
  final String? immunizationClientId;
  final String? notes;

  Map<String, dynamic> toJson() => {
    'reactionTypeId': reactionTypeId,
    if (immunizationRecordId.isNotEmpty)
      'immunizationRecordId': immunizationRecordId,
    if (immunizationClientId != null)
      'immunizationClientId': immunizationClientId,
    if (notes != null) 'notes': notes,
  };
}

/// Request body for `POST /api/v1/visits` (`V1CreateVisitRequest`).
class CreateVisitRequest {
  const CreateVisitRequest({
    this.childId = '',
    this.childMedicalRecordId,
    required this.facilityId,
    required this.visitDate,
    this.temperature,
    this.isDateEstimated = false,
    this.commit = true,
    this.immunizations = const [],
    this.growthMeasurement,
    this.kipiReports = const [],
  });

  factory CreateVisitRequest.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'childId': final String childId,
        'facilityId': final String facilityId,
        'visitDate': final String visitDateStr,
      } =>
        CreateVisitRequest(
          childId: childId,
          facilityId: facilityId,
          visitDate: DateTime.parse(visitDateStr),
          temperature: json['temperature'] != null
              ? (json['temperature'] as num).toDouble()
              : null,
          isDateEstimated: json['isDateEstimated'] as bool? ?? false,
          commit: json['commit'] as bool? ?? true,
          immunizations:
              (json['immunizations'] as List<dynamic>?)
                  ?.map(
                    (e) => CreateImmunizationRecordInput.fromJson(
                      e as Map<String, dynamic>,
                    ),
                  )
                  .toList() ??
              const [],
          growthMeasurement: json['growthMeasurement'] is Map<String, dynamic>
              ? CreateGrowthMeasurementRecordInput.fromJson(
                  json['growthMeasurement'] as Map<String, dynamic>,
                )
              : null,
          kipiReports:
              (json['kipiReports'] as List<dynamic>?)
                  ?.map(
                    (e) => CreateKipiReportRecordInput.fromJson(
                      e as Map<String, dynamic>,
                    ),
                  )
                  .toList() ??
              const [],
        ),
      _ => throw const FormatException('Failed to parse CreateVisitRequest'),
    };
  }

  /// Target child ID.
  final String childId;

  /// Optional medical record ID for offline LUAR walk-in visits.
  final String? childMedicalRecordId;

  /// Clinical encounter facility ID.
  final String facilityId;

  /// Clinical date/time of encounter.
  final DateTime visitDate;

  /// Body temperature in Celsius.
  final double? temperature;

  /// Whether the date was estimated.
  final bool isDateEstimated;

  /// Whether to commit immediately (`true`) or save as uncommitted draft (`false`).
  final bool commit;

  /// Administered vaccine doses.
  final List<CreateImmunizationRecordInput> immunizations;

  /// Anthropometric growth measurements taken.
  final CreateGrowthMeasurementRecordInput? growthMeasurement;

  /// KIPI adverse events reported.
  final List<CreateKipiReportRecordInput> kipiReports;

  Map<String, dynamic> toJson() => {
    if (childId.isNotEmpty) 'childId': childId,
    if (childMedicalRecordId != null)
      'childMedicalRecordId': childMedicalRecordId,
    'facilityId': facilityId,
    'visitDate': toUtcMidnightIsoString(visitDate),
    if (temperature != null) 'temperature': temperature,
    'isDateEstimated': isDateEstimated,
    'commit': commit,
    'immunizations': immunizations.map((e) => e.toJson()).toList(),
    if (growthMeasurement != null)
      'growthMeasurement': growthMeasurement!.toJson(),
    'kipiReports': kipiReports.map((e) => e.toJson()).toList(),
  };
}
