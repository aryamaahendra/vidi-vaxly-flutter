import 'package:flutter/widgets.dart';

import '../../../../shared/widgets/roster_pagination_controls.dart';

/// Minimal pagination controls for the Overdue Outreach roster.
class OverduePaginationControls extends StatelessWidget {
  const OverduePaginationControls({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPageSelected,
    this.onPageSizeChanged,
  });

  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final ValueChanged<int> onPageSelected;
  final ValueChanged<int>? onPageSizeChanged;

  @override
  Widget build(BuildContext context) {
    return RosterPaginationControls(
      keyPrefix: 'overdue',
      currentPage: currentPage,
      totalPages: totalPages,
      totalItems: totalItems,
      pageSize: pageSize,
      onPageSelected: onPageSelected,
      onPageSizeChanged: onPageSizeChanged,
    );
  }
}
