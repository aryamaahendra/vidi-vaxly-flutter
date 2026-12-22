import 'package:flutter/foundation.dart';

import '../../core/utils/date_utils.dart';
import 'posyandu_schedule_status.dart';
import 'schedule_staff.dart';
import 'schedule_vaccine_summary.dart';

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
    final DateTime? parsedDate = switch (rawDate) {
      final String s => DateTime.tryParse(s),
      final DateTime d => d,
      _ => null,
    };
    final scheduledDate = parsedDate != null ? toUtcMidnight(parsedDate) : null;

    final rawStatus = json['status'] as String? ?? '';

    final rawStaff = json['staff'] as List<dynamic>? ?? [];
    final staff = rawStaff
        .whereType<Map<String, dynamic>>()
        .map(ScheduleStaff.fromJson)
        .toList();

    final rawVaccineSummary = json['vaccineSummary'] as List<dynamic>? ?? [];
    final vaccineSummary = rawVaccineSummary
        .whereType<Map<String, dynamic>>()
        .map(ScheduleVaccineSummary.fromJson)
        .toList();

    final rawFacility = json['facility'];
    final rawWilayah = json['wilayah'];
    final facilityName =
        (json['facilityName'] as String?) ??
        (rawFacility is Map<String, dynamic>
            ? rawFacility['name'] as String?
            : null) ??
        (json['facility_name'] as String?) ??
        '';
    final wilayahId =
        (json['wilayahId'] as String?) ??
        (rawWilayah is Map<String, dynamic>
            ? rawWilayah['id'] as String?
            : null) ??
        (json['wilayah_id'] as String?);
    final wilayahName =
        (json['wilayahName'] as String?) ??
        (rawWilayah is Map<String, dynamic>
            ? rawWilayah['name'] as String?
            : null) ??
        (json['wilayah_name'] as String?);

    return PosyanduScheduleListItem(
      id: json['id'] as String? ?? '',
      facilityId: json['facilityId'] as String? ?? '',
      facilityName: facilityName,
      scheduledDate: scheduledDate,
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String?,
      status: PosyanduScheduleStatus.fromString(rawStatus),
      notes: json['notes'] as String?,
      active: json['active'] as bool? ?? true,
      wilayahId: wilayahId,
      wilayahName: wilayahName,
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
  final DateTime? scheduledDate;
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

  /// Formatted calendar date (e.g. "6 Nov 2026"), or "Date unavailable".
  String get formattedDate => scheduledDate != null
      ? formatUtcDate(scheduledDate!)
      : 'Date unavailable';

  /// Formatted time window (e.g. "08:00 – 11:30").
  String get formattedTime => formatSessionTime(startTime, endTime);

  /// Comma-separated assigned staff names or "Unassigned".
  String get assignedStaffNames => formatAssignedStaff(staff);
}
