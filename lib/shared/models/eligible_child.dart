import 'package:flutter/foundation.dart';

import '../../core/utils/date_utils.dart';

/// Service status of an eligible child for a given Posyandu session.
enum EligibleChildServiceStatus {
  pending,
  partial,
  served;

  static EligibleChildServiceStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'PENDING' => EligibleChildServiceStatus.pending,
      'PARTIAL' => EligibleChildServiceStatus.partial,
      'SERVED' => EligibleChildServiceStatus.served,
      _ => EligibleChildServiceStatus.pending,
    };
  }

  String toWire() {
    return switch (this) {
      EligibleChildServiceStatus.pending => 'PENDING',
      EligibleChildServiceStatus.partial => 'PARTIAL',
      EligibleChildServiceStatus.served => 'SERVED',
    };
  }

  String get label {
    return switch (this) {
      EligibleChildServiceStatus.pending => 'Pending',
      EligibleChildServiceStatus.partial => 'Partial',
      EligibleChildServiceStatus.served => 'Served',
    };
  }
}

/// Suggested vaccine dose for an eligible child during a Posyandu session.
@immutable
class SuggestedDose {
  const SuggestedDose({
    required this.vaccineId,
    required this.vaccineName,
    this.urgency = 'due_on_date',
    this.administeredOnScheduleDate = false,
    this.dueDate,
    this.administeredDate,
  });

  factory SuggestedDose.fromJson(Map<String, dynamic> json) {
    return SuggestedDose(
      vaccineId: json['vaccineId'] as String? ?? '',
      vaccineName: json['vaccineName'] as String? ?? '',
      urgency: json['urgency'] as String? ?? 'due_on_date',
      administeredOnScheduleDate:
          json['administeredOnScheduleDate'] as bool? ?? false,
      dueDate: json['dueDate'] != null
          ? () {
              final parsed = DateTime.tryParse(json['dueDate'] as String);
              return parsed != null ? toUtcMidnight(parsed) : null;
            }()
          : null,
      administeredDate: json['administeredDate'] != null
          ? () {
              final parsed = DateTime.tryParse(
                json['administeredDate'] as String,
              );
              return parsed != null ? toUtcMidnight(parsed) : null;
            }()
          : null,
    );
  }

  final String vaccineId;
  final String vaccineName;
  final String urgency;
  final bool administeredOnScheduleDate;
  final DateTime? dueDate;
  final DateTime? administeredDate;

  bool get isOverdue => urgency.toLowerCase() == 'overdue';
  String? get formattedDueDate =>
      dueDate != null ? formatUtcDate(dueDate!) : null;

  String? get formattedAdministeredDate =>
      administeredDate != null ? formatUtcDate(administeredDate!) : null;
}

/// Child expected at a Posyandu Schedule session.
@immutable
class EligibleChild {
  const EligibleChild({
    required this.id,
    required this.name,
    this.canonicalChildIdOverride,
    this.medicalRecordId,
    this.dateOfBirth,
    this.gender,
    this.serviceStatus = EligibleChildServiceStatus.pending,
    this.guardianName,
    this.guardianPhone,
    this.guardianRelationship,
    this.suggestedDoses = const [],
  });

  factory EligibleChild.fromJson(Map<String, dynamic> json) {
    final childObj = json['child'] is Map<String, dynamic>
        ? json['child'] as Map<String, dynamic>
        : null;

    final id = json['id'] as String? ?? '';
    final canonicalId = childObj != null && childObj['id'] != null
        ? childObj['id'] as String
        : id;

    final name = childObj != null && childObj['name'] != null
        ? childObj['name'] as String
        : (json['name'] as String? ?? '');

    final rawDob = childObj != null && childObj['dateOfBirth'] != null
        ? childObj['dateOfBirth'] as String
        : (json['dateOfBirth'] as String?);

    final sex = (childObj != null && childObj['sex'] != null)
        ? childObj['sex'] as String
        : (childObj != null && childObj['gender'] != null
              ? childObj['gender'] as String
              : ((json['sex'] as String?) ?? (json['gender'] as String?)));

    final medicalRecordId =
        childObj != null && childObj['medicalRecordId'] != null
        ? childObj['medicalRecordId'] as String
        : (json['medicalRecordId'] as String?);

    final rawStatus = json['serviceStatus'] as String? ?? 'PENDING';

    final relationship =
        (json['relationshipType'] as String?) ??
        (json['relationship'] as String?) ??
        (json['guardianRelationship'] as String?);

    final rawDoses = json['suggestedDoses'] as List<dynamic>? ?? [];
    final doses = rawDoses
        .whereType<Map<String, dynamic>>()
        .map(SuggestedDose.fromJson)
        .toList();

    return EligibleChild(
      id: id,
      canonicalChildIdOverride: canonicalId.isNotEmpty ? canonicalId : null,
      name: name,
      medicalRecordId: medicalRecordId,
      dateOfBirth: rawDob != null
          ? () {
              final parsed = DateTime.tryParse(rawDob);
              return parsed != null ? toUtcMidnight(parsed) : null;
            }()
          : null,
      gender: sex,
      serviceStatus: EligibleChildServiceStatus.fromString(rawStatus),
      guardianName: json['guardianName'] as String?,
      guardianPhone: json['guardianPhone'] as String?,
      guardianRelationship: relationship,
      suggestedDoses: doses,
    );
  }

  final String id;
  final String name;
  final String? canonicalChildIdOverride;
  final String? medicalRecordId;
  final DateTime? dateOfBirth;
  final String? gender;
  final EligibleChildServiceStatus serviceStatus;
  final String? guardianName;
  final String? guardianPhone;
  final String? guardianRelationship;
  final List<SuggestedDose> suggestedDoses;

  /// Canonical Child ID for `/children/:id` navigation.
  String get canonicalChildId => canonicalChildIdOverride ?? id;

  /// Calculates approximate age in months/years or formats UTC date of birth.
  String get formattedAge {
    if (dateOfBirth == null) return '-';
    final now = DateTime.now();
    final dob = dateOfBirth!;
    final totalMonths = (now.year - dob.year) * 12 + (now.month - dob.month);
    if (totalMonths < 0) return '0m';
    if (totalMonths < 24) return '${totalMonths}m';
    final years = totalMonths ~/ 12;
    final remMonths = totalMonths % 12;
    return remMonths == 0 ? '${years}y' : '${years}y ${remMonths}m';
  }

  /// Returns formatted UTC date of birth (e.g. "15 Jun 2024") avoiding timezone day-shift.
  String get formattedDateOfBirth =>
      dateOfBirth == null ? '-' : formatUtcDate(dateOfBirth!);
}
