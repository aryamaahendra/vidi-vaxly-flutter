import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/breakpoints.dart';

const double _kStepperControlHeight = 48;

/// Footer split pagination stepper for the Children roster.
///
/// Displays the visible item range and optional page-size selector on the left,
/// paired with first/previous/jump/next/last controls on the right.
class ChildrenPaginationControls extends StatelessWidget {
  const ChildrenPaginationControls({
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
    if (totalItems == 0) {
      return const SizedBox.shrink();
    }

    final tokens = context.visualTokens;
    final safeTotalPages = totalPages < 1 ? 1 : totalPages;
    final onPrevious = currentPage > 1
        ? () => onPageSelected(currentPage - 1)
        : null;
    final onNext = currentPage < safeTotalPages
        ? () => onPageSelected(currentPage + 1)
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runAlignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _formatRangeSummary(currentPage, pageSize, totalItems),
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  color: tokens.inkMuted,
                ),
              ),
              if (onPageSizeChanged != null)
                _PageSizeDropdownButton(
                  pageSize: pageSize,
                  onPageSizeChanged: onPageSizeChanged!,
                ),
            ],
          ),
          _StepperControlsRow(
            currentPage: currentPage,
            totalPages: safeTotalPages,
            onPageSelected: onPageSelected,
            onPrevious: onPrevious,
            onNext: onNext,
          ),
        ],
      ),
    );
  }
}

String _formatRangeSummary(int currentPage, int pageSize, int totalItems) {
  if (totalItems == 0) return '0 of 0';
  final start = ((currentPage - 1) * pageSize) + 1;
  final end = (currentPage * pageSize).clamp(start, totalItems);
  return '$start–$end of $totalItems';
}

class _StepperControlsRow extends StatelessWidget {
  const _StepperControlsRow({
    required this.currentPage,
    required this.totalPages,
    required this.onPageSelected,
    required this.onPrevious,
    required this.onNext,
  });

  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageSelected;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  static const _pageSizesDialogLimit = 60;

  void _showQuickJumpDialog(BuildContext context) {
    final pageCount = totalPages.clamp(1, _pageSizesDialogLimit);
    showFDialog<void>(
      context: context,
      builder: (dialogContext, style, animation) => FDialog(
        animation: animation,
        builder: (context, dialogStyle) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Jump to Page', style: dialogStyle.titleTextStyle),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 360,
                  maxHeight: 280,
                ),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List<Widget>.generate(pageCount, (index) {
                      final page = index + 1;
                      final isActive = page == currentPage;
                      final tokens = dialogContext.visualTokens;
                      return FTappable(
                        onPress: () {
                          Navigator.of(dialogContext).pop();
                          onPageSelected(page);
                        },
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: _kStepperControlHeight,
                            minHeight: _kStepperControlHeight,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isActive ? tokens.accent : tokens.surface,
                            borderRadius: BorderRadius.circular(
                              tokens.badgeRadius,
                            ),
                            border: Border.all(
                              color: isActive
                                  ? tokens.borderStrong
                                  : tokens.borderColor,
                              width: tokens.borderWidth,
                            ),
                          ),
                          child: Text(
                            '$page',
                            style: AppTheme.monoTextStyle(
                              dialogContext,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isActive ? tokens.onAccent : tokens.ink,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FButton(
                    variant: .outline,
                    onPress: () => Navigator.of(dialogContext).pop(),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final isCompact = context.isCompact;

    return IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isCompact) ...[
            _PlushNavIconButton(
              icon: FLucideIcons.chevronsLeft,
              tooltip: 'First page',
              onPressed: currentPage > 1 ? () => onPageSelected(1) : null,
            ),
            const SizedBox(width: 6),
          ],
          _PlushNavIconButton(
            key: const Key('children_pagination_prev_button'),
            icon: FLucideIcons.chevronLeft,
            tooltip: 'Previous page',
            onPressed: onPrevious,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FTappable(
              key: const Key('children_pagination_jump_button'),
              onPress: totalPages > 1
                  ? () => _showQuickJumpDialog(context)
                  : null,
              child: Container(
                constraints: const BoxConstraints(
                  minHeight: _kStepperControlHeight,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tokens.primarySoft,
                  borderRadius: BorderRadius.circular(tokens.badgeRadius),
                  border: Border.all(
                    color: tokens.borderColor,
                    width: tokens.borderWidth,
                  ),
                ),
                child: Text(
                  'Page $currentPage of $totalPages',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.primarySoftText,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _PlushNavIconButton(
            key: const Key('children_pagination_next_button'),
            icon: FLucideIcons.chevronRight,
            tooltip: 'Next page',
            onPressed: onNext,
          ),
          if (!isCompact) ...[
            const SizedBox(width: 6),
            _PlushNavIconButton(
              icon: FLucideIcons.chevronsRight,
              tooltip: 'Last page',
              onPressed: currentPage < totalPages
                  ? () => onPageSelected(totalPages)
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _PlushNavIconButton extends StatelessWidget {
  const _PlushNavIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final enabled = onPressed != null;

    return FTooltip(
      tipBuilder: (context, _) => Text(tooltip),
      child: FTappable(
        onPress: onPressed,
        child: Container(
          constraints: const BoxConstraints(
            minWidth: _kStepperControlHeight,
            minHeight: _kStepperControlHeight,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: enabled ? tokens.surface : tokens.paperAlt,
            borderRadius: BorderRadius.circular(tokens.badgeRadius),
            border: Border.all(
              color: enabled
                  ? tokens.borderColor
                  : tokens.borderColor.withValues(alpha: 0.35),
              width: tokens.borderWidth,
            ),
          ),
          child: Icon(
            icon,
            size: 18,
            color: enabled
                ? tokens.ink
                : tokens.inkMuted.withValues(alpha: 0.45),
          ),
        ),
      ),
    );
  }
}

class _PageSizeDropdownButton extends StatelessWidget {
  const _PageSizeDropdownButton({
    required this.pageSize,
    required this.onPageSizeChanged,
  });

  final int pageSize;
  final ValueChanged<int> onPageSizeChanged;

  static const _pageSizes = [10, 15, 25, 50];

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return FPopoverMenu.tiles(
      key: const Key('children_pagination_page_size_button'),
      menu: [
        FTileGroup(
          children: _pageSizes
              .map(
                (size) => FTile(
                  title: Text('$size / page'),
                  onPress: () => onPageSizeChanged(size),
                ),
              )
              .toList(),
        ),
      ],
      builder: (context, controller, child) =>
          FTappable(onPress: controller.toggle, child: child!),
      child: Container(
        constraints: const BoxConstraints(minHeight: _kStepperControlHeight),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.badgeRadius),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$pageSize / pg',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
            const SizedBox(width: 4),
            Icon(FLucideIcons.chevronDown, size: 16, color: tokens.inkMuted),
          ],
        ),
      ),
    );
  }
}
