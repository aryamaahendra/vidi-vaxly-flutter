import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';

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
    final l10n = context.l10n;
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
            l10n.schedulesPaginationTotal(totalItems),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              color: tokens.inkMuted,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Semantics(
                label: l10n.paginationPreviousPage,
                child: FButton.icon(
                  key: const Key('schedules_pagination_prev_button'),
                  variant: FButtonVariant.outline,
                  onPress: onPrevious,
                  child: const Icon(RemixIcons.arrow_left_s_line),
                ),
              ),
              Text(
                l10n.schedulesPaginationPageOf(
                  currentPage,
                  totalPages < 1 ? 1 : totalPages,
                ),
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              Semantics(
                label: l10n.paginationNextPage,
                child: FButton.icon(
                  key: const Key('schedules_pagination_next_button'),
                  variant: FButtonVariant.outline,
                  onPress: onNext,
                  child: const Icon(RemixIcons.arrow_right_s_line),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
