import 'child_guardian.dart';
import 'immunization_status.dart';

/// Growth measurement summary for a child.
class ChildGrowthMeasurement {
  const ChildGrowthMeasurement({
    required this.weightKg,
    required this.heightCm,
    this.measuredAt,
  });

  factory ChildGrowthMeasurement.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'weightKg': final num weightKg, 'heightCm': final num heightCm} =>
        ChildGrowthMeasurement(
          weightKg: weightKg.toDouble(),
          heightCm: heightCm.toDouble(),
          measuredAt: json['measuredAt'] != null
              ? DateTime.parse(json['measuredAt'] as String)
              : null,
        ),
      _ => throw const FormatException(
        'Failed to parse ChildGrowthMeasurement',
      ),
    };
  }

  final double weightKg;
  final double heightCm;
  final DateTime? measuredAt;

  Map<String, dynamic> toJson() => {
    'weightKg': weightKg,
    'heightCm': heightCm,
    if (measuredAt != null) 'measuredAt': measuredAt!.toIso8601String(),
  };
}

/// Child summary item in the paginated roster (`GET /api/v1/children`).
class ChildListItem {
  const ChildListItem({
    required this.id,
    required this.name,
    required this.medicalRecordId,
    required this.dateOfBirth,
    required this.sex,
    required this.wilayah,
    this.guardians = const [],
    this.immunizationStatus,
    this.lastVisitDate,
    this.latestGrowthMeasurement,
    this.version = 1,
    this.clientId,
    this.isProvisional = false,
  });

  factory ChildListItem.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'medicalRecordId': final String medicalRecordId,
        'dateOfBirth': final String dateOfBirth,
        'sex': final String sex,
        'wilayah': final Map<String, dynamic> wilayah,
      } =>
        ChildListItem(
          id: id,
          name: name,
          medicalRecordId: medicalRecordId,
          dateOfBirth: DateTime.parse(dateOfBirth),
          sex: ChildSex.fromString(sex),
          wilayah: ChildWilayahSummary.fromJson(wilayah),
          guardians:
              (json['guardians'] as List<dynamic>?)
                  ?.map(
                    (g) => ChildGuardian.fromJson(g as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          immunizationStatus: json['immunizationStatus'] is Map<String, dynamic>
              ? ChildRosterImmunizationStatus.fromJson(
                  json['immunizationStatus'] as Map<String, dynamic>,
                )
              : null,
          lastVisitDate: json['lastVisitDate'] != null
              ? DateTime.tryParse(json['lastVisitDate'] as String)
              : null,
          latestGrowthMeasurement:
              json['latestGrowthMeasurement'] is Map<String, dynamic>
              ? ChildGrowthMeasurement.fromJson(
                  json['latestGrowthMeasurement'] as Map<String, dynamic>,
                )
              : null,
          version: (json['version'] as num?)?.toInt() ?? 1,
          clientId: json['clientId'] as String?,
          isProvisional: json['isProvisional'] as bool? ?? false,
        ),
      _ => throw const FormatException('Failed to parse ChildListItem'),
    };
  }

  final String id;
  final String name;
  final String medicalRecordId;
  final DateTime dateOfBirth;
  final ChildSex sex;
  final ChildWilayahSummary wilayah;
  final List<ChildGuardian> guardians;
  final ChildRosterImmunizationStatus? immunizationStatus;
  final DateTime? lastVisitDate;
  final ChildGrowthMeasurement? latestGrowthMeasurement;
  final int version;
  final String? clientId;
  final bool isProvisional;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'medicalRecordId': medicalRecordId,
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'sex': sex.toWire(),
    'wilayah': wilayah.toJson(),
    'guardians': guardians.map((g) => g.toJson()).toList(),
    if (immunizationStatus != null)
      'immunizationStatus': immunizationStatus!.toJson(),
    if (lastVisitDate != null)
      'lastVisitDate': lastVisitDate!.toIso8601String(),
    if (latestGrowthMeasurement != null)
      'latestGrowthMeasurement': latestGrowthMeasurement!.toJson(),
  };
}

/// Lightweight Wilayah summary attached to child models.
class ChildWilayahSummary {
  const ChildWilayahSummary({
    required this.id,
    required this.name,
    this.code,
    this.level,
  });

  factory ChildWilayahSummary.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => ChildWilayahSummary(
        id: id,
        name: name,
        code: json['code'] as String?,
        level: json['level'] as String?,
      ),
      _ => throw const FormatException('Failed to parse ChildWilayahSummary'),
    };
  }

  final String id;
  final String name;
  final String? code;
  final String? level;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (code != null) 'code': code,
    if (level != null) 'level': level,
  };
}

/// Immunization summary for child in roster list (`V1ImmunizationStatusResponse`).
class ChildRosterImmunizationStatus {
  const ChildRosterImmunizationStatus({
    required this.childId,
    required this.childOverallStatus,
    this.seriesCompletion,
  });

  factory ChildRosterImmunizationStatus.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'childId': final String childId,
        'childOverallStatus': final String childOverallStatus,
      } =>
        ChildRosterImmunizationStatus(
          childId: childId,
          childOverallStatus: childOverallStatus,
          seriesCompletion: json['seriesCompletion'] != null
              ? SeriesCompletion.fromJson(
                  json['seriesCompletion'] as Map<String, dynamic>,
                )
              : null,
        ),
      _ => throw const FormatException(
        'Failed to parse ChildRosterImmunizationStatus',
      ),
    };
  }

  final String childId;
  final String childOverallStatus;
  final SeriesCompletion? seriesCompletion;

  Map<String, dynamic> toJson() => {
    'childId': childId,
    'childOverallStatus': childOverallStatus,
    if (seriesCompletion != null)
      'seriesCompletion': seriesCompletion!.toJson(),
  };
}
