import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';

/// Pagination controls for the Overdue Outreach Roster.
class OverduePaginationControls extends StatelessWidget {
  const OverduePaginationControls({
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
            'Total: $totalItems overdue children',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              color: tokens.inkMuted,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FTooltip(
                tipBuilder: (context, _) => const Text('Previous page'),
                child: FButton.icon(
                  key: const Key('overdue_pagination_prev_button'),
                  onPress: onPrevious,
                  child: const Icon(FLucideIcons.chevronLeft),
                ),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'Page $currentPage of ${totalPages < 1 ? 1 : totalPages}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ),
              FTooltip(
                tipBuilder: (context, _) => const Text('Next page'),
                child: FButton.icon(
                  key: const Key('overdue_pagination_next_button'),
                  onPress: onNext,
                  child: const Icon(FLucideIcons.chevronRight),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
