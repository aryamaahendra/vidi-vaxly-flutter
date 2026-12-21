import 'package:flutter/foundation.dart';

import '../../core/utils/date_utils.dart';
import 'eligible_child.dart';
import 'posyandu_schedule_status.dart';
import 'schedule_staff.dart';
import 'schedule_staff_conflict.dart';
import 'schedule_vaccine_summary.dart';

/// Full detail model for a Posyandu Schedule (`GET /api/v1/posyandu-schedules/{id}`).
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
    final parsedDate = rawDate != null ? DateTime.tryParse(rawDate) : null;
    final scheduledDate = parsedDate != null ? toUtcMidnight(parsedDate) : null;

    final rawStatus = json['status'] as String? ?? '';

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
  final DateTime? scheduledDate;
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

  /// Formatted calendar date (e.g. "6 Nov 2026"), or "Date unavailable".
  String get formattedDate => scheduledDate != null
      ? formatUtcDate(scheduledDate!)
      : 'Date unavailable';

  /// Formatted time window (e.g. "08:00 – 11:30").
  String get formattedTime => formatSessionTime(startTime, endTime);

  /// Comma-separated assigned staff names or "Unassigned".
  String get assignedStaffNames => formatAssignedStaff(staff);

  /// Copy with helper for test overrides.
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
