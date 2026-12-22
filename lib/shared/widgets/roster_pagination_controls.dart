import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';

const double _kStepperControlHeight = 48;

/// Minimal pagination controls for the Overdue Outreach roster.
///
/// Mirrors `PaginationControls.tsx` (`minimal` variant): a 1px top hairline,
/// a per-page selector (`[5, 10, 15, 25]`) on the left, and a
/// `< [pageInput] / totalPages >` pill stepper on the right.
class RosterPaginationControls extends StatelessWidget {
  const RosterPaginationControls({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    required this.pageSize,
    required this.onPageSelected,
    this.onPageSizeChanged,
    this.keyPrefix = 'roster',
  });

  final String keyPrefix;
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

    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final safeTotalPages = totalPages < 1 ? 1 : totalPages;
    final safePage = currentPage.clamp(1, safeTotalPages);
    final onPrevious = safePage > 1 ? () => onPageSelected(safePage - 1) : null;
    final onNext = safePage < safeTotalPages
        ? () => onPageSelected(safePage + 1)
        : null;

    return Container(
      padding: const EdgeInsets.only(top: 12, bottom: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (onPageSizeChanged != null)
            Flexible(
              child: _PageSizeDropdownButton(
                keyPrefix: keyPrefix,
                pageSize: pageSize,
                onPageSizeChanged: onPageSizeChanged!,
              ),
            )
          else
            Flexible(
              child: Text(
                l10n.paginationTotalItems(totalItems),
                overflow: TextOverflow.ellipsis,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  color: tokens.inkMuted,
                ),
              ),
            ),
          const SizedBox(width: 8),
          _MinimalPillStepper(
            keyPrefix: keyPrefix,
            currentPage: safePage,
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

class _MinimalPillStepper extends StatefulWidget {
  const _MinimalPillStepper({
    required this.keyPrefix,
    required this.currentPage,
    required this.totalPages,
    required this.onPageSelected,
    required this.onPrevious,
    required this.onNext,
  });

  final String keyPrefix;
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageSelected;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<_MinimalPillStepper> createState() => _MinimalPillStepperState();
}

class _MinimalPillStepperState extends State<_MinimalPillStepper> {
  late final TextEditingController _pageController;
  late final FocusNode _pageFocusNode;

  @override
  void initState() {
    super.initState();
    _pageController = TextEditingController(text: '${widget.currentPage}');
    _pageFocusNode = FocusNode()..addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant _MinimalPillStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentPage != oldWidget.currentPage &&
        !_pageFocusNode.hasFocus) {
      _pageController.text = '${widget.currentPage}';
    }
  }

  @override
  void dispose() {
    _pageFocusNode.removeListener(_handleFocusChange);
    _pageFocusNode.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_pageFocusNode.hasFocus) {
      _pageController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _pageController.text.length,
      );
      return;
    }
    _commitPageInput();
  }

  void _commitPageInput() {
    final trimmed = _pageController.text.trim();
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      _pageController.text = '${widget.currentPage}';
      return;
    }
    final target = parsed.clamp(1, widget.totalPages);
    _pageController.text = '$target';
    if (target != widget.currentPage) {
      widget.onPageSelected(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final radius = BorderRadius.circular(tokens.buttonRadius);
    final isEditable = widget.totalPages > 1;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: radius,
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PillStepperIconButton(
                key: Key('${widget.keyPrefix}_pagination_prev_button'),
                icon: RemixIcons.arrow_left_s_line,
                tooltip: l10n.paginationPreviousPage,
                onPressed: widget.onPrevious,
              ),
              Container(width: 1, color: tokens.divider),
              GestureDetector(
                key: Key('${widget.keyPrefix}_pagination_jump_button'),
                behavior: HitTestBehavior.opaque,
                onTap: isEditable ? _pageFocusNode.requestFocus : null,
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: _kStepperControlHeight,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 32,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tokens.paper,
                          borderRadius: BorderRadius.circular(
                            tokens.badgeRadius,
                          ),
                          border: Border.all(color: tokens.divider, width: 1),
                        ),
                        child: IntrinsicWidth(
                          child: EditableText(
                            key: Key(
                              '${widget.keyPrefix}_pagination_page_input',
                            ),
                            controller: _pageController,
                            focusNode: _pageFocusNode,
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isEditable
                                  ? tokens.ink
                                  : tokens.ink.withValues(alpha: 0.6),
                            ),
                            cursorColor: tokens.primary,
                            backgroundCursorColor: tokens.paper,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            readOnly: !isEditable,
                            onSubmitted: (_) => _commitPageInput(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '/ ${widget.totalPages}',
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(width: 1, color: tokens.divider),
              _PillStepperIconButton(
                key: Key('${widget.keyPrefix}_pagination_next_button'),
                icon: RemixIcons.arrow_right_s_line,
                tooltip: l10n.paginationNextPage,
                onPressed: widget.onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PillStepperIconButton extends StatelessWidget {
  const _PillStepperIconButton({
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
          child: Icon(
            icon,
            size: 16,
            color: enabled
                ? tokens.ink
                : tokens.inkMuted.withValues(alpha: 0.4),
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
    this.keyPrefix = 'roster',
  });

  final String keyPrefix;
  final int pageSize;
  final ValueChanged<int> onPageSizeChanged;

  static const _defaultPageSizes = [5, 10, 15, 25];

  List<int> get _resolvedPageSizes {
    final sizes = <int>{..._defaultPageSizes};
    if (pageSize > 0) {
      sizes.add(pageSize);
    }
    return sizes.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;

    return FPopoverMenu.tiles(
      key: Key('${keyPrefix}_pagination_page_size_button'),
      menu: [
        FTileGroup(
          children: _resolvedPageSizes
              .map(
                (size) => FTile(
                  title: Text(l10n.paginationPerPage(size)),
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
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: Align(
          widthFactor: 1.0,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  l10n.paginationPerPage(pageSize),
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: tokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                RemixIcons.arrow_down_s_line,
                size: 14,
                color: tokens.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
