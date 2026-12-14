import 'child_guardian.dart';
import 'child_list_item.dart';
import 'immunization_status.dart';

/// Guardian representation returned in clinical triage summary (`V1TriageGuardianResponse`).
class TriageGuardian {
  const TriageGuardian({
    required this.id,
    required this.name,
    required this.relationship,
    this.phone,
  });

  factory TriageGuardian.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'relationship': final String relationship,
      } =>
        TriageGuardian(
          id: id,
          name: name,
          relationship: relationship,
          phone: json['phone'] as String?,
        ),
      _ => throw const FormatException('Failed to parse TriageGuardian'),
    };
  }

  final String id;
  final String name;
  final String relationship;
  final String? phone;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'relationship': relationship,
    if (phone != null) 'phone': phone,
  };
}

/// Growth measurement summary in triage lookup (`V1TriageGrowthMeasurementResponse`).
class TriageGrowthMeasurement {
  const TriageGrowthMeasurement({
    required this.weightKg,
    required this.heightCm,
    required this.visitDate,
    this.headCircumferenceCm,
  });

  factory TriageGrowthMeasurement.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'weightKg': final num weightKg,
        'heightCm': final num heightCm,
        'visitDate': final String visitDate,
      } =>
        TriageGrowthMeasurement(
          weightKg: weightKg.toDouble(),
          heightCm: heightCm.toDouble(),
          visitDate: DateTime.parse(visitDate),
          headCircumferenceCm: (json['headCircumferenceCm'] as num?)
              ?.toDouble(),
        ),
      _ => throw const FormatException(
        'Failed to parse TriageGrowthMeasurement',
      ),
    };
  }

  final double weightKg;
  final double heightCm;
  final DateTime visitDate;
  final double? headCircumferenceCm;

  Map<String, dynamic> toJson() => {
    'weightKg': weightKg,
    'heightCm': heightCm,
    'visitDate': visitDate.toIso8601String(),
    if (headCircumferenceCm != null) 'headCircumferenceCm': headCircumferenceCm,
  };
}

/// Recent clinical visit record in triage lookup (`V1TriageRecentVisitResponse`).
class TriageRecentVisit {
  const TriageRecentVisit({
    required this.id,
    required this.visitDate,
    required this.facilityName,
    this.administeredVaccines = const [],
  });

  factory TriageRecentVisit.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'visitDate': final String visitDate,
        'facilityName': final String facilityName,
        'administeredVaccines': final List<dynamic> administeredVaccines,
      } =>
        TriageRecentVisit(
          id: id,
          visitDate: DateTime.parse(visitDate),
          facilityName: facilityName,
          administeredVaccines: administeredVaccines
              .map((e) => e.toString())
              .toList(),
        ),
      _ => throw const FormatException('Failed to parse TriageRecentVisit'),
    };
  }

  final String id;
  final DateTime visitDate;
  final String facilityName;
  final List<String> administeredVaccines;

  Map<String, dynamic> toJson() => {
    'id': id,
    'visitDate': visitDate.toIso8601String(),
    'facilityName': facilityName,
    'administeredVaccines': administeredVaccines,
  };
}

/// Enriched triage immunization status (`V1ClinicalTriageImmunizationStatusResponse`).
class TriageImmunizationStatus {
  const TriageImmunizationStatus({
    required this.childId,
    this.childOverallStatus,
    required this.dosesCompleted,
    this.vaccines = const [],
    this.overdueDoses = const [],
    this.nextDueDoses = const [],
    this.dosesDueToday = const [],
    this.seriesCompletion,
  });

  factory TriageImmunizationStatus.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'childId': final String childId,
        'dosesCompleted': final num dosesCompleted,
      } =>
        TriageImmunizationStatus(
          childId: childId,
          childOverallStatus: switch (json['childOverallStatus']) {
            final String raw when raw.isNotEmpty =>
              ChildOverallStatus.fromString(raw),
            _ => null,
          },
          dosesCompleted: dosesCompleted.toInt(),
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
          dosesDueToday:
              (json['dosesDueToday'] as List<dynamic>?)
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
      _ => throw const FormatException(
        'Failed to parse TriageImmunizationStatus',
      ),
    };
  }

  final String childId;
  final ChildOverallStatus? childOverallStatus;
  final int dosesCompleted;
  final List<VaccineStatusResult> vaccines;
  final List<DoseStatusResult> overdueDoses;
  final List<DoseStatusResult> nextDueDoses;
  final List<DoseStatusResult> dosesDueToday;
  final SeriesCompletion? seriesCompletion;

  Map<String, dynamic> toJson() => {
    'childId': childId,
    if (childOverallStatus != null)
      'childOverallStatus': childOverallStatus!.toWire(),
    'dosesCompleted': dosesCompleted,
    'vaccines': vaccines.map((v) => v.toJson()).toList(),
    'overdueDoses': overdueDoses.map((d) => d.toJson()).toList(),
    'nextDueDoses': nextDueDoses.map((d) => d.toJson()).toList(),
    'dosesDueToday': dosesDueToday.map((d) => d.toJson()).toList(),
    if (seriesCompletion != null)
      'seriesCompletion': seriesCompletion!.toJson(),
  };
}

/// Complete clinical triage response returned by `GET /api/v1/children/lookup/{medicalRecordId}`.
class ClinicalTriage {
  const ClinicalTriage({
    required this.id,
    required this.name,
    required this.sex,
    required this.dateOfBirth,
    required this.medicalRecordId,
    required this.active,
    required this.wilayah,
    required this.immunizationStatus,
    this.bloodType,
    this.disability,
    this.contraindications,
    this.guardians = const [],
    this.latestGrowthMeasurement,
    this.recentVisits = const [],
  });

  factory ClinicalTriage.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'sex': final String sex,
        'dateOfBirth': final String dateOfBirth,
        'medicalRecordId': final String medicalRecordId,
        'active': final bool active,
        'wilayah': final Map<String, dynamic> wilayah,
        'immunizationStatus': final Map<String, dynamic> immunizationStatus,
      } =>
        ClinicalTriage(
          id: id,
          name: name,
          sex: ChildSex.fromString(sex),
          dateOfBirth: DateTime.parse(dateOfBirth),
          medicalRecordId: medicalRecordId,
          active: active,
          wilayah: ChildWilayahSummary.fromJson(wilayah),
          immunizationStatus: TriageImmunizationStatus.fromJson(
            immunizationStatus,
          ),
          bloodType: json['bloodType'] != null
              ? ChildBloodType.fromString(json['bloodType'] as String)
              : null,
          disability: json['disability'] as String?,
          contraindications: json['contraindications'] as String?,
          guardians:
              (json['guardians'] as List<dynamic>?)
                  ?.map(
                    (g) => TriageGuardian.fromJson(g as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          latestGrowthMeasurement:
              json['latestGrowthMeasurement'] is Map<String, dynamic>
              ? TriageGrowthMeasurement.fromJson(
                  json['latestGrowthMeasurement'] as Map<String, dynamic>,
                )
              : null,
          recentVisits:
              (json['recentVisits'] as List<dynamic>?)
                  ?.map(
                    (v) =>
                        TriageRecentVisit.fromJson(v as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
        ),
      _ => throw const FormatException('Failed to parse ClinicalTriage'),
    };
  }

  final String id;
  final String name;
  final ChildSex sex;
  final DateTime dateOfBirth;
  final String medicalRecordId;
  final bool active;
  final ChildWilayahSummary wilayah;
  final TriageImmunizationStatus immunizationStatus;
  final ChildBloodType? bloodType;
  final String? disability;
  final String? contraindications;
  final List<TriageGuardian> guardians;
  final TriageGrowthMeasurement? latestGrowthMeasurement;
  final List<TriageRecentVisit> recentVisits;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'sex': sex.toWire(),
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'medicalRecordId': medicalRecordId,
    'active': active,
    'wilayah': wilayah.toJson(),
    'immunizationStatus': immunizationStatus.toJson(),
    if (bloodType != null) 'bloodType': bloodType!.toWire(),
    if (disability != null) 'disability': disability,
    if (contraindications != null) 'contraindications': contraindications,
    'guardians': guardians.map((g) => g.toJson()).toList(),
    if (latestGrowthMeasurement != null)
      'latestGrowthMeasurement': latestGrowthMeasurement!.toJson(),
    'recentVisits': recentVisits.map((v) => v.toJson()).toList(),
  };
}
