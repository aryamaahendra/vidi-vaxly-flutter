import 'package:flutter/foundation.dart';

import '../../../../core/utils/date_utils.dart';

/// Lifecycle status for a Posyandu Schedule session.
enum PosyanduScheduleStatus {
  upcoming,
  today,
  completed;

  static PosyanduScheduleStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'UPCOMING' => PosyanduScheduleStatus.upcoming,
      'TODAY' => PosyanduScheduleStatus.today,
      'COMPLETED' => PosyanduScheduleStatus.completed,
      _ => PosyanduScheduleStatus.upcoming,
    };
  }

  String toWire() {
    return switch (this) {
      PosyanduScheduleStatus.upcoming => 'UPCOMING',
      PosyanduScheduleStatus.today => 'TODAY',
      PosyanduScheduleStatus.completed => 'COMPLETED',
    };
  }

  String get label {
    return switch (this) {
      PosyanduScheduleStatus.upcoming => 'Upcoming',
      PosyanduScheduleStatus.today => 'Today',
      PosyanduScheduleStatus.completed => 'Completed',
    };
  }
}

/// Assigned healthcare worker / staff member on a schedule.
@immutable
class ScheduleStaff {
  const ScheduleStaff({
    required this.id,
    required this.name,
    this.email,
    this.role,
  });

  factory ScheduleStaff.fromJson(Map<String, dynamic> json) {
    return ScheduleStaff(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String?,
      role: json['role'] as String?,
    );
  }

  final String id;
  final String name;
  final String? email;
  final String? role;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (email != null) 'email': email,
      if (role != null) 'role': role,
    };
  }
}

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

  Map<String, dynamic> toJson() {
    return {
      'vaccineId': vaccineId,
      'vaccineName': vaccineName,
      'totalSuggestedDoses': totalSuggestedDoses,
      'pendingDoses': pendingDoses,
      'administeredDoses': administeredDoses,
    };
  }
}

/// Posyandu schedule summary item in paginated list (`GET /api/v1/posyandu-schedules`).
@immutable
class PosyanduScheduleListItem {
  const PosyanduScheduleListItem({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    required this.scheduledDate,
    required this.startTime,
    required this.status,
    this.endTime,
    this.notes,
    this.active = true,
    this.wilayahId,
    this.wilayahName,
    this.staff = const [],
    this.eligibleChildrenCount = 0,
    this.servedChildrenCount = 0,
    this.totalSuggestedDoses = 0,
    this.vaccineSummary = const [],
  });

  factory PosyanduScheduleListItem.fromJson(Map<String, dynamic> json) {
    final rawDate = json['scheduledDate'];
    final parsedDate = rawDate != null
        ? DateTime.tryParse(rawDate.toString()) ?? DateTime.now()
        : DateTime.now();

    final rawStatus = json['status'] as String? ?? 'UPCOMING';
    final status = PosyanduScheduleStatus.fromString(rawStatus);

    final rawStaff = json['staff'] as List<dynamic>?;
    final staff = rawStaff != null
        ? rawStaff
              .whereType<Map<String, dynamic>>()
              .map(ScheduleStaff.fromJson)
              .toList()
        : const <ScheduleStaff>[];

    final rawVaccine = json['vaccineSummary'] as List<dynamic>?;
    final vaccineSummary = rawVaccine != null
        ? rawVaccine
              .whereType<Map<String, dynamic>>()
              .map(ScheduleVaccineSummary.fromJson)
              .toList()
        : const <ScheduleVaccineSummary>[];

    return PosyanduScheduleListItem(
      id: json['id'] as String? ?? '',
      facilityId: json['facilityId'] as String? ?? '',
      facilityName: json['facilityName'] as String? ?? '',
      scheduledDate: toUtcMidnight(parsedDate),
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String?,
      status: status,
      notes: json['notes'] as String?,
      active: json['active'] as bool? ?? true,
      wilayahId: json['wilayahId'] as String?,
      wilayahName: json['wilayahName'] as String?,
      staff: staff,
      eligibleChildrenCount: json['eligibleChildrenCount'] as int? ?? 0,
      servedChildrenCount: json['servedChildrenCount'] as int? ?? 0,
      totalSuggestedDoses: json['totalSuggestedDoses'] as int? ?? 0,
      vaccineSummary: vaccineSummary,
    );
  }

  final String id;
  final String facilityId;
  final String facilityName;
  final DateTime scheduledDate;
  final String startTime;
  final String? endTime;
  final PosyanduScheduleStatus status;
  final String? notes;
  final bool active;
  final String? wilayahId;
  final String? wilayahName;
  final List<ScheduleStaff> staff;
  final int eligibleChildrenCount;
  final int servedChildrenCount;
  final int totalSuggestedDoses;
  final List<ScheduleVaccineSummary> vaccineSummary;

  /// Returns formatted UTC date (e.g. "15 Jun 2026") avoiding local timezone day-shift.
  String get formattedDate {
    final utc = scheduledDate.toUtc();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${utc.day} ${months[utc.month - 1]} ${utc.year}';
  }

  /// Formatted session time range (e.g. "08:00 - 11:30" or "08:00").
  String get formattedTime {
    if (endTime != null && endTime!.isNotEmpty) {
      return '$startTime - $endTime';
    }
    return startTime;
  }

  /// Comma-separated assigned staff names, or "Unassigned".
  String get assignedStaffNames {
    if (staff.isEmpty) return 'Unassigned';
    return staff.map((s) => s.name).join(', ');
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'facilityId': facilityId,
      'facilityName': facilityName,
      'scheduledDate': toUtcMidnightIsoString(scheduledDate),
      'startTime': startTime,
      if (endTime != null) 'endTime': endTime,
      'status': status.toWire(),
      if (notes != null) 'notes': notes,
      'active': active,
      if (wilayahId != null) 'wilayahId': wilayahId,
      if (wilayahName != null) 'wilayahName': wilayahName,
      'staff': staff.map((s) => s.toJson()).toList(),
      'eligibleChildrenCount': eligibleChildrenCount,
      'servedChildrenCount': servedChildrenCount,
      'totalSuggestedDoses': totalSuggestedDoses,
      'vaccineSummary': vaccineSummary.map((v) => v.toJson()).toList(),
    };
  }
}

/// Paginated response from `GET /api/v1/posyandu-schedules`.
@immutable
class PaginatedPosyanduSchedules {
  const PaginatedPosyanduSchedules({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory PaginatedPosyanduSchedules.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(PosyanduScheduleListItem.fromJson)
        .toList();

    return PaginatedPosyanduSchedules(
      items: items,
      total: json['total'] as int? ?? 0,
      page: json['page'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? 15,
      totalPages: json['totalPages'] as int? ?? 1,
    );
  }

  final List<PosyanduScheduleListItem> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  bool get hasNextPage => page < totalPages;
  bool get hasPreviousPage => page > 1;

  Map<String, dynamic> toJson() {
    return {
      'items': items.map((e) => e.toJson()).toList(),
      'total': total,
      'page': page,
      'pageSize': pageSize,
      'totalPages': totalPages,
    };
  }
}

/// Staff conflict entry when a staff member is double-booked on another schedule.
@immutable
class ScheduleStaffConflict {
  const ScheduleStaffConflict({
    required this.staffId,
    required this.staffName,
    required this.conflictingScheduleId,
    required this.conflictingFacilityName,
    required this.conflictingStartTime,
    this.conflictingEndTime,
  });

  factory ScheduleStaffConflict.fromJson(Map<String, dynamic> json) {
    return ScheduleStaffConflict(
      staffId: json['staffId'] as String? ?? '',
      staffName: json['staffName'] as String? ?? '',
      conflictingScheduleId: json['conflictingScheduleId'] as String? ?? '',
      conflictingFacilityName: json['conflictingFacilityName'] as String? ?? '',
      conflictingStartTime: json['conflictingStartTime'] as String? ?? '',
      conflictingEndTime: json['conflictingEndTime'] as String?,
    );
  }

  final String staffId;
  final String staffName;
  final String conflictingScheduleId;
  final String conflictingFacilityName;
  final String conflictingStartTime;
  final String? conflictingEndTime;

  String get formattedConflictTime {
    if (conflictingEndTime != null && conflictingEndTime!.isNotEmpty) {
      return '$conflictingStartTime - $conflictingEndTime';
    }
    return conflictingStartTime;
  }

  Map<String, dynamic> toJson() {
    return {
      'staffId': staffId,
      'staffName': staffName,
      'conflictingScheduleId': conflictingScheduleId,
      'conflictingFacilityName': conflictingFacilityName,
      'conflictingStartTime': conflictingStartTime,
      if (conflictingEndTime != null) 'conflictingEndTime': conflictingEndTime,
    };
  }
}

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
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      administeredDate: json['administeredDate'] != null
          ? DateTime.tryParse(json['administeredDate'] as String)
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

  Map<String, dynamic> toJson() {
    return {
      'vaccineId': vaccineId,
      'vaccineName': vaccineName,
      'urgency': urgency,
      'administeredOnScheduleDate': administeredOnScheduleDate,
      if (dueDate != null) 'dueDate': toUtcMidnightIsoString(dueDate!),
      if (administeredDate != null)
        'administeredDate': toUtcMidnightIsoString(administeredDate!),
    };
  }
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
        (json['relationship'] as String?);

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
          ? toUtcMidnight(DateTime.tryParse(rawDob) ?? DateTime.now())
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
  final String? canonicalChildIdOverride;
  final String name;
  final String? medicalRecordId;
  final DateTime? dateOfBirth;
  final String? gender;
  final EligibleChildServiceStatus serviceStatus;
  final String? guardianName;
  final String? guardianPhone;
  final String? guardianRelationship;
  final List<SuggestedDose> suggestedDoses;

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
  String get formattedDateOfBirth {
    if (dateOfBirth == null) return '-';
    final utc = dateOfBirth!.toUtc();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${utc.day} ${months[utc.month - 1]} ${utc.year}';
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'child': {
        'id': canonicalChildId,
        'name': name,
        if (medicalRecordId != null) 'medicalRecordId': medicalRecordId,
        if (dateOfBirth != null)
          'dateOfBirth': toUtcMidnightIsoString(dateOfBirth!),
        if (gender != null) 'gender': gender,
      },
      'serviceStatus': serviceStatus.toWire(),
      if (guardianName != null) 'guardianName': guardianName,
      if (guardianPhone != null) 'guardianPhone': guardianPhone,
      if (guardianRelationship != null)
        'relationshipType': guardianRelationship,
      'suggestedDoses': suggestedDoses.map((d) => d.toJson()).toList(),
    };
  }
}

/// Full Posyandu Schedule detail entity (`GET /api/v1/posyandu-schedules/{id}`).
@immutable
class PosyanduScheduleDetail {
  const PosyanduScheduleDetail({
    required this.id,
    required this.facilityId,
    required this.facilityName,
    required this.scheduledDate,
    required this.startTime,
    required this.status,
    this.facilityCode,
    this.facilityAddress,
    this.endTime,
    this.notes,
    this.active = true,
    this.wilayahId,
    this.wilayahName,
    this.staff = const [],
    this.staffConflicts = const [],
    this.vaccineSummary = const [],
    this.eligibleChildrenCount = 0,
    this.servedChildrenCount = 0,
    this.totalSuggestedDoses = 0,
    this.eligibleChildren = const [],
  });

  factory PosyanduScheduleDetail.fromJson(Map<String, dynamic> json) {
    final rawStaff = json['staff'] as List<dynamic>? ?? [];
    final staff = rawStaff
        .whereType<Map<String, dynamic>>()
        .map(ScheduleStaff.fromJson)
        .toList();

    final rawConflicts = json['staffConflicts'] as List<dynamic>? ?? [];
    final staffConflicts = rawConflicts
        .whereType<Map<String, dynamic>>()
        .map(ScheduleStaffConflict.fromJson)
        .toList();

    final rawVaccineSummary = json['vaccineSummary'] as List<dynamic>? ?? [];
    final vaccineSummary = rawVaccineSummary
        .whereType<Map<String, dynamic>>()
        .map(ScheduleVaccineSummary.fromJson)
        .toList();

    final rawEligible = json['eligibleChildren'] as List<dynamic>? ?? [];
    final eligibleChildren = rawEligible
        .whereType<Map<String, dynamic>>()
        .map(EligibleChild.fromJson)
        .toList();

    final rawDate = json['scheduledDate'] as String?;
    final parsedDate = rawDate != null
        ? (DateTime.tryParse(rawDate) ?? DateTime.now())
        : DateTime.now();
    final scheduledDate = toUtcMidnight(parsedDate);

    final rawStatus = json['status'] as String? ?? 'UPCOMING';

    // Derive counts if omitted
    final eligibleCount =
        json['eligibleChildrenCount'] as int? ?? eligibleChildren.length;
    final servedCount =
        json['servedChildrenCount'] as int? ??
        eligibleChildren
            .where((c) => c.serviceStatus == EligibleChildServiceStatus.served)
            .length;
    final suggestedCount =
        json['totalSuggestedDoses'] as int? ??
        eligibleChildren.fold<int>(
          0,
          (acc, c) => acc + c.suggestedDoses.length,
        );

    return PosyanduScheduleDetail(
      id: json['id'] as String? ?? '',
      facilityId: json['facilityId'] as String? ?? '',
      facilityName: json['facilityName'] as String? ?? '',
      facilityCode: json['facilityCode'] as String?,
      facilityAddress: json['facilityAddress'] as String?,
      scheduledDate: scheduledDate,
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String?,
      status: PosyanduScheduleStatus.fromString(rawStatus),
      notes: json['notes'] as String?,
      active: json['active'] as bool? ?? true,
      wilayahId: json['wilayahId'] as String?,
      wilayahName: json['wilayahName'] as String?,
      staff: staff,
      staffConflicts: staffConflicts,
      vaccineSummary: vaccineSummary,
      eligibleChildrenCount: eligibleCount,
      servedChildrenCount: servedCount,
      totalSuggestedDoses: suggestedCount,
      eligibleChildren: eligibleChildren,
    );
  }

  final String id;
  final String facilityId;
  final String facilityName;
  final String? facilityCode;
  final String? facilityAddress;
  final DateTime scheduledDate;
  final String startTime;
  final String? endTime;
  final PosyanduScheduleStatus status;
  final String? notes;
  final bool active;
  final String? wilayahId;
  final String? wilayahName;
  final List<ScheduleStaff> staff;
  final List<ScheduleStaffConflict> staffConflicts;
  final List<ScheduleVaccineSummary> vaccineSummary;
  final int eligibleChildrenCount;
  final int servedChildrenCount;
  final int totalSuggestedDoses;
  final List<EligibleChild> eligibleChildren;

  bool get hasStaffConflicts => staffConflicts.isNotEmpty;

  /// Returns formatted UTC date avoiding local timezone day-shift.
  String get formattedDate {
    final utc = scheduledDate.toUtc();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${utc.day} ${months[utc.month - 1]} ${utc.year}';
  }

  /// Formatted session time range.
  String get formattedTime {
    if (endTime != null && endTime!.isNotEmpty) {
      return '$startTime - $endTime';
    }
    return startTime;
  }

  /// Comma-separated assigned staff names.
  String get assignedStaffNames {
    if (staff.isEmpty) return 'Unassigned';
    return staff.map((s) => s.name).join(', ');
  }

  PosyanduScheduleDetail copyWith({
    String? id,
    String? facilityId,
    String? facilityName,
    String? facilityCode,
    String? facilityAddress,
    DateTime? scheduledDate,
    String? startTime,
    String? endTime,
    PosyanduScheduleStatus? status,
    String? notes,
    bool? active,
    String? wilayahId,
    String? wilayahName,
    List<ScheduleStaff>? staff,
    List<ScheduleStaffConflict>? staffConflicts,
    List<ScheduleVaccineSummary>? vaccineSummary,
    int? eligibleChildrenCount,
    int? servedChildrenCount,
    int? totalSuggestedDoses,
    List<EligibleChild>? eligibleChildren,
  }) {
    return PosyanduScheduleDetail(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      facilityName: facilityName ?? this.facilityName,
      facilityCode: facilityCode ?? this.facilityCode,
      facilityAddress: facilityAddress ?? this.facilityAddress,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      active: active ?? this.active,
      wilayahId: wilayahId ?? this.wilayahId,
      wilayahName: wilayahName ?? this.wilayahName,
      staff: staff ?? this.staff,
      staffConflicts: staffConflicts ?? this.staffConflicts,
      vaccineSummary: vaccineSummary ?? this.vaccineSummary,
      eligibleChildrenCount:
          eligibleChildrenCount ?? this.eligibleChildrenCount,
      servedChildrenCount: servedChildrenCount ?? this.servedChildrenCount,
      totalSuggestedDoses: totalSuggestedDoses ?? this.totalSuggestedDoses,
      eligibleChildren: eligibleChildren ?? this.eligibleChildren,
    );
  }
}
