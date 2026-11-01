import 'package:flutter/foundation.dart';

import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/models/user.dart';

/// Aggregated metrics and preview items for the field dashboard summary.
///
/// Per ADR 0002 (Strict OpenAPI v1 Client Composition), the mobile client
/// aggregates dashboard summaries client-side from:
/// - `GET /api/v1/children?page=1&pageSize=5`
/// - `GET /api/v1/immunizations/overdue?page=1&pageSize=5`
/// - `CurrentUser.facilities` from session
@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.totalChildren,
    required this.recentChildren,
    required this.overdueCount,
    required this.topOverdueChildren,
    required this.assignedFacilityCount,
    required this.assignedFacilities,
  });

  final int totalChildren;
  final List<ChildListItem> recentChildren;
  final int overdueCount;
  final List<OverdueChild> topOverdueChildren;
  final int assignedFacilityCount;
  final List<AssignedFacility> assignedFacilities;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DashboardSummary &&
          runtimeType == other.runtimeType &&
          totalChildren == other.totalChildren &&
          listEquals(recentChildren, other.recentChildren) &&
          overdueCount == other.overdueCount &&
          listEquals(topOverdueChildren, other.topOverdueChildren) &&
          assignedFacilityCount == other.assignedFacilityCount &&
          listEquals(assignedFacilities, other.assignedFacilities);

  @override
  int get hashCode => Object.hash(
    totalChildren,
    Object.hashAll(recentChildren),
    overdueCount,
    Object.hashAll(topOverdueChildren),
    assignedFacilityCount,
    Object.hashAll(assignedFacilities),
  );
}
