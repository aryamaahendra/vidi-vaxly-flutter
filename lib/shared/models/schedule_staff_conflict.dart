import 'package:flutter/foundation.dart';

import '../../core/utils/date_utils.dart';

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

  String get formattedConflictTime =>
      formatSessionTime(conflictingStartTime, conflictingEndTime);
}
