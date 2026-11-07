import 'package:flutter/foundation.dart';

import 'posyandu_schedule_list_item.dart';

/// Paginated Posyandu Schedule response envelope (`GET /api/v1/posyandu-schedules`).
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
}
