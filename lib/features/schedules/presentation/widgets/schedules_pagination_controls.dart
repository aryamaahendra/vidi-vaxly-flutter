import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';

/// Pagination controls for Posyandu Schedules list.
class SchedulesPaginationControls extends StatelessWidget {
  const SchedulesPaginationControls({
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
            'Total: $totalItems schedules',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              color: tokens.inkMuted,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                label: 'Previous page',
                child: FButton.icon(
                  key: const Key('schedules_pagination_prev_button'),
                  variant: FButtonVariant.outline,
                  onPress: onPrevious,
                  child: const Icon(FLucideIcons.chevronLeft),
                ),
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
              Semantics(
                label: 'Next page',
                child: FButton.icon(
                  key: const Key('schedules_pagination_next_button'),
                  variant: FButtonVariant.outline,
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
