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
