import 'package:flutter/foundation.dart';

import '../../l10n/app_localizations.dart';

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
}

/// Formats assigned staff names as comma-separated or a localized unassigned label.
String formatAssignedStaff(
  List<ScheduleStaff> staff, {
  AppLocalizations? l10n,
}) {
  if (staff.isEmpty) {
    return l10n?.schedulesStaffUnassigned ?? 'Unassigned';
  }
  return staff.map((s) => s.name).join(', ');
}
