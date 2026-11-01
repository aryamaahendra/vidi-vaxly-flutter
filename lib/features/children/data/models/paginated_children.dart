import 'child_list_item.dart';

/// Paginated children response envelope (`V1PaginatedChildrenResponse`).
class PaginatedChildren {
  const PaginatedChildren({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory PaginatedChildren.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'items': final List<dynamic> items,
        'total': final num total,
        'page': final num page,
        'pageSize': final num pageSize,
        'totalPages': final num totalPages,
      } =>
        PaginatedChildren(
          items: items
              .map((e) => ChildListItem.fromJson(e as Map<String, dynamic>))
              .toList(),
          total: total.toInt(),
          page: page.toInt(),
          pageSize: pageSize.toInt(),
          totalPages: totalPages.toInt(),
        ),
      _ => throw const FormatException('Failed to parse PaginatedChildren'),
    };
  }

  final List<ChildListItem> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  bool get hasNextPage => page < totalPages;
  bool get hasPreviousPage => page > 1;

  Map<String, dynamic> toJson() => {
    'items': items.map((e) => e.toJson()).toList(),
    'total': total,
    'page': page,
    'pageSize': pageSize,
    'totalPages': totalPages,
  };
}
