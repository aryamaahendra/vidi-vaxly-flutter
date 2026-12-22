import 'package:flutter/foundation.dart';

import 'child_guardian.dart';

/// Range classification for overdue immunization outreach.
enum OverdueRange {
  under1Month,
  oneToThreeMonths,
  overThreeMonths;

  static OverdueRange fromString(String value) {
    return switch (value.toLowerCase()) {
      'under_1_month' || 'under1month' => OverdueRange.under1Month,
      '1_to_3_months' || 'onetothreemonths' => OverdueRange.oneToThreeMonths,
      'over_3_months' || 'overthreemonths' => OverdueRange.overThreeMonths,
      _ => throw FormatException('Unknown OverdueRange: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      OverdueRange.under1Month => 'under_1_month',
      OverdueRange.oneToThreeMonths => '1_to_3_months',
      OverdueRange.overThreeMonths => 'over_3_months',
    };
  }

  String get label {
    return switch (this) {
      OverdueRange.under1Month => 'Under 1 month',
      OverdueRange.oneToThreeMonths => '1–3 months',
      OverdueRange.overThreeMonths => 'Over 3 months',
    };
  }
}

/// A specific vaccine dose that is overdue for a child.
@immutable
class OverdueChildDose {
  const OverdueChildDose({
    required this.vaccineName,
    required this.doseNumber,
    required this.dueDate,
    this.recommendedAgeMonths,
    this.daysOverdue,
  });

  factory OverdueChildDose.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'vaccineName': final String vaccineName,
        'doseNumber': final num doseNumber,
        'dueDate': final String dueDate,
      } =>
        OverdueChildDose(
          vaccineName: vaccineName,
          doseNumber: doseNumber.toInt(),
          dueDate: DateTime.parse(dueDate),
          recommendedAgeMonths: (json['recommendedAgeMonths'] as num?)?.toInt(),
          daysOverdue: (json['daysOverdue'] as num?)?.toInt(),
        ),
      _ => throw const FormatException('Failed to parse OverdueChildDose'),
    };
  }

  final String vaccineName;
  final int doseNumber;
  final DateTime dueDate;
  final int? recommendedAgeMonths;
  final int? daysOverdue;

  Map<String, dynamic> toJson() => {
    'vaccineName': vaccineName,
    'doseNumber': doseNumber,
    'dueDate': dueDate.toIso8601String(),
    if (recommendedAgeMonths != null)
      'recommendedAgeMonths': recommendedAgeMonths,
    if (daysOverdue != null) 'daysOverdue': daysOverdue,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverdueChildDose &&
          runtimeType == other.runtimeType &&
          vaccineName == other.vaccineName &&
          doseNumber == other.doseNumber &&
          dueDate == other.dueDate &&
          recommendedAgeMonths == other.recommendedAgeMonths &&
          daysOverdue == other.daysOverdue;

  @override
  int get hashCode => Object.hash(
    vaccineName,
    doseNumber,
    dueDate,
    recommendedAgeMonths,
    daysOverdue,
  );
}

/// Guardian contact information for an overdue child.
@immutable
class OverdueGuardian {
  const OverdueGuardian({
    required this.id,
    required this.name,
    this.phone,
    this.relationship,
  });

  factory OverdueGuardian.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'name': final String name} => OverdueGuardian(
        id: json['id'] as String? ?? '',
        name: name,
        phone: json['phone'] as String?,
        relationship: json['relationship'] as String?,
      ),
      _ => throw const FormatException('Failed to parse OverdueGuardian'),
    };
  }

  final String id;
  final String name;
  final String? phone;
  final String? relationship;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (phone != null) 'phone': phone,
    if (relationship != null) 'relationship': relationship,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverdueGuardian &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          phone == other.phone &&
          relationship == other.relationship;

  @override
  int get hashCode => Object.hash(id, name, phone, relationship);
}

/// Child model in the overdue outreach roster (`GET /api/v1/immunizations/overdue`).
@immutable
class OverdueChild {
  const OverdueChild({
    required this.id,
    required this.name,
    required this.medicalRecordId,
    this.facilityId,
    this.facilityName,
    this.wilayahId = '',
    this.wilayahName = '',
    this.lastVisitDate,
    required this.dateOfBirth,
    required this.sex,
    required this.daysOverdue,
    this.guardians = const [],
    this.overdueDoses = const [],
  });

  factory OverdueChild.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'medicalRecordId': final String medicalRecordId,
      } =>
        OverdueChild(
          id: id,
          name: name,
          medicalRecordId: medicalRecordId,
          facilityId: json['facilityId'] as String?,
          facilityName: json['facilityName'] as String?,
          wilayahId: json['wilayahId'] as String? ?? '',
          wilayahName: json['wilayahName'] as String? ?? '',
          lastVisitDate: DateTime.tryParse(
            json['lastVisitDate'] as String? ?? '',
          ),
          dateOfBirth: json['dateOfBirth'] != null
              ? DateTime.parse(json['dateOfBirth'] as String)
              : DateTime.now(),
          sex: json['sex'] != null
              ? ChildSex.fromString(json['sex'] as String)
              : ChildSex.male,
          daysOverdue: (json['daysOverdue'] as num?)?.toInt() ?? 0,
          guardians:
              (json['guardians'] as List<dynamic>?)
                  ?.map(
                    (g) => OverdueGuardian.fromJson(g as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          overdueDoses:
              (json['overdueDoses'] as List<dynamic>?)
                  ?.map(
                    (d) => OverdueChildDose.fromJson(d as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
        ),
      _ => throw const FormatException('Failed to parse OverdueChild'),
    };
  }

  final String id;
  final String name;
  final String medicalRecordId;
  final String? facilityId;
  final String? facilityName;
  final String wilayahId;
  final String wilayahName;
  final DateTime? lastVisitDate;
  final DateTime dateOfBirth;
  final ChildSex sex;
  final int daysOverdue;
  final List<OverdueGuardian> guardians;
  final List<OverdueChildDose> overdueDoses;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'medicalRecordId': medicalRecordId,
    'facilityId': facilityId,
    'facilityName': facilityName,
    'wilayahId': wilayahId,
    'wilayahName': wilayahName,
    if (lastVisitDate != null)
      'lastVisitDate': lastVisitDate!.toIso8601String(),
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'sex': sex.toWire(),
    'daysOverdue': daysOverdue,
    'guardians': guardians.map((g) => g.toJson()).toList(),
    'overdueDoses': overdueDoses.map((d) => d.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverdueChild &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          medicalRecordId == other.medicalRecordId &&
          facilityId == other.facilityId &&
          facilityName == other.facilityName &&
          wilayahId == other.wilayahId &&
          wilayahName == other.wilayahName &&
          lastVisitDate == other.lastVisitDate &&
          dateOfBirth == other.dateOfBirth &&
          sex == other.sex &&
          daysOverdue == other.daysOverdue &&
          listEquals(guardians, other.guardians) &&
          listEquals(overdueDoses, other.overdueDoses);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    medicalRecordId,
    facilityId,
    facilityName,
    wilayahId,
    wilayahName,
    lastVisitDate,
    dateOfBirth,
    sex,
    daysOverdue,
    Object.hashAll(guardians),
    Object.hashAll(overdueDoses),
  );
}

/// Paginated overdue outreach response envelope (`V1OverdueListResponse`).
@immutable
class OverdueListResponse {
  const OverdueListResponse({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
    required this.hasNextPage,
    required this.hasPreviousPage,
  });

  factory OverdueListResponse.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'items': final List<dynamic> items,
        'total': final num total,
        'page': final num page,
        'pageSize': final num pageSize,
        'totalPages': final num totalPages,
      } =>
        OverdueListResponse(
          items: items
              .map((e) => OverdueChild.fromJson(e as Map<String, dynamic>))
              .toList(),
          total: total.toInt(),
          page: page.toInt(),
          pageSize: pageSize.toInt(),
          totalPages: totalPages.toInt(),
          hasNextPage:
              json['hasNextPage'] as bool? ??
              (page.toInt() < totalPages.toInt()),
          hasPreviousPage:
              json['hasPreviousPage'] as bool? ?? (page.toInt() > 1),
        ),
      _ => throw const FormatException('Failed to parse OverdueListResponse'),
    };
  }

  final List<OverdueChild> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;
  final bool hasNextPage;
  final bool hasPreviousPage;

  Map<String, dynamic> toJson() => {
    'items': items.map((e) => e.toJson()).toList(),
    'total': total,
    'page': page,
    'pageSize': pageSize,
    'totalPages': totalPages,
    'hasNextPage': hasNextPage,
    'hasPreviousPage': hasPreviousPage,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverdueListResponse &&
          runtimeType == other.runtimeType &&
          listEquals(items, other.items) &&
          total == other.total &&
          page == other.page &&
          pageSize == other.pageSize &&
          totalPages == other.totalPages &&
          hasNextPage == other.hasNextPage &&
          hasPreviousPage == other.hasPreviousPage;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(items),
    total,
    page,
    pageSize,
    totalPages,
    hasNextPage,
    hasPreviousPage,
  );
}
