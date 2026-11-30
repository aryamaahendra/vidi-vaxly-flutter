import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Pagination controls showing page count and Previous / Next buttons.
class ChildrenPaginationControls extends StatelessWidget {
  const ChildrenPaginationControls({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.onPrevious,
    required this.onNext,
  });

  final int currentPage;
  final int totalPages;
  final int totalItems;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runAlignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            'Total: $totalItems children',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              color: tokens.inkMuted,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton.outlined(
                key: const Key('children_pagination_prev_button'),
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Previous page',
                onPressed: onPrevious,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Page $currentPage of ${totalPages < 1 ? 1 : totalPages}',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
              ),
              IconButton.outlined(
                key: const Key('children_pagination_next_button'),
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Next page',
                onPressed: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
