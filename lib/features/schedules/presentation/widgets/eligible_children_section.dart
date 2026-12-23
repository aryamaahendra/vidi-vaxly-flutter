import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/schedules_providers.dart';
import 'eligible_child_card.dart';
import 'eligible_children_filter_controls.dart';
import 'eligible_children_filter_sheet.dart';
import 'eligible_children_table.dart';

/// Eligible children roster using Variant 3: ultra-compact single-row search
/// and Filter toolbar with removable active filter chips.
///
/// Opens a bottom sheet (`showFSheet`) on compact viewports (`< 600px`) and
/// toggles an inline filter card on medium/wide viewports (`>= 600px`).
class EligibleChildrenSection extends StatefulWidget {
  const EligibleChildrenSection({
    super.key,
    required this.allChildren,
    required this.filteredChildren,
    required this.filter,
    required this.searchController,
    required this.onFilterChanged,
    required this.onChildDetail,
    required this.onRecordVisit,
    this.sessionDate,
  });

  final List<EligibleChild> allChildren;
  final List<EligibleChild> filteredChildren;
  final EligibleChildrenRosterFilter filter;
  final TextEditingController searchController;
  final ValueChanged<EligibleChildrenRosterFilter> onFilterChanged;
  final ValueChanged<EligibleChild> onChildDetail;
  final ValueChanged<EligibleChild> onRecordVisit;
  final DateTime? sessionDate;

  @override
  State<EligibleChildrenSection> createState() =>
      _EligibleChildrenSectionState();
}

class _EligibleChildrenSectionState extends State<EligibleChildrenSection> {
  bool _showInlineFilters = false;

  Future<void> _onFilterButtonPressed(bool isCompact) async {
    if (!isCompact) {
      setState(() => _showInlineFilters = !_showInlineFilters);
      return;
    }

    final result = await showEligibleChildrenFilterSheet(
      context: context,
      allChildren: widget.allChildren,
      initialFilter: widget.filter,
      searchQuery: widget.searchController.text,
    );
    if (!mounted || result == null) return;
    widget.onFilterChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final isCompact = MediaQuery.sizeOf(context).width < Breakpoints.medium;
    final totalCount = widget.allChildren.length;
    final activeCount = widget.filter.activeFilterCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.scheduleEligibleChildrenTitle,
                style: AppTheme.displayTextStyle(context, fontSize: 17),
              ),
            ),
            Text(
              '${widget.filteredChildren.length} / $totalCount',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Single-row compact search + Filter button toolbar (matched visible heights)
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          spacing: 8,
          children: [
            Expanded(
              child: FTextField(
                key: const Key('eligible_search_field'),
                size: .lg,
                control: FTextFieldControl.managed(
                  controller: widget.searchController,
                ),
                hint: l10n.scheduleEligibleSearchHint,
                style: .delta(
                  contentPadding: .value(
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                prefixBuilder: (context, style, states) => const Padding(
                  padding: EdgeInsetsDirectional.only(start: 12),
                  child: Icon(RemixIcons.search_line, size: 18),
                ),
                suffixBuilder: (context, style, states) =>
                    widget.searchController.text.isNotEmpty
                    ? Semantics(
                        label: l10n.commonClearSearch,
                        button: true,
                        child: FButton.icon(
                          key: const Key('eligible_search_clear_button'),
                          variant: FButtonVariant.ghost,
                          onPress: () => widget.searchController.clear(),
                          child: const Icon(RemixIcons.close_line, size: 18),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            FButton(
              key: const Key('eligible_filter_button'),
              variant: FButtonVariant.outline,
              size: .lg,
              style: .delta(
                contentStyle: .delta(
                  padding: .value(
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              prefix: const Icon(RemixIcons.equalizer_line, size: 18),
              suffix: activeCount > 0
                  ? FBadge(
                      child: Text(
                        '$activeCount',
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: tokens.onPrimary,
                        ),
                      ),
                    )
                  : null,
              onPress: () => _onFilterButtonPressed(isCompact),
              child: Text(l10n.scheduleEligibleFilterButton),
            ),
          ],
        ),

        // Inline expandable filter card on medium/wide viewports
        if (!isCompact && _showInlineFilters) ...[
          const SizedBox(height: 10),
          AppSurfaceCard(
            key: const Key('eligible_inline_filter_panel'),
            padding: const EdgeInsets.all(14),
            color: tokens.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                EligibleChildrenFilterControls(
                  allChildren: widget.allChildren,
                  filter: widget.filter,
                  onChanged: widget.onFilterChanged,
                ),
                if (widget.filter.hasActiveFilters) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FButton(
                      key: const Key('eligible_inline_filter_reset'),
                      variant: .ghost,
                      prefix: const Icon(RemixIcons.refresh_line, size: 16),
                      onPress: () => widget.onFilterChanged(
                        const EligibleChildrenRosterFilter(),
                      ),
                      child: Text(l10n.commonReset),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        // Removable active filter chips (shown only when a filter is active)
        if (widget.filter.hasActiveFilters) ...[
          const SizedBox(height: 10),
          _ActiveFilterChipsRow(
            filter: widget.filter,
            onFilterChanged: widget.onFilterChanged,
          ),
        ],
        const SizedBox(height: 12),

        if (totalCount == 0)
          AppSurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.scheduleEligibleEmpty,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          )
        else if (widget.filteredChildren.isEmpty)
          AppSurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.scheduleEligibleEmptyFiltered,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final useTable = constraints.maxWidth >= 780 && textScale <= 1.25;
              if (useTable) {
                return EligibleChildrenTable(
                  children: widget.filteredChildren,
                  sessionDate: widget.sessionDate,
                  onChildDetail: widget.onChildDetail,
                  onRecordVisit: widget.onRecordVisit,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final child in widget.filteredChildren)
                    EligibleChildCard(
                      child: child,
                      sessionDate: widget.sessionDate,
                      onDetail: () => widget.onChildDetail(child),
                      onRecordVisit: () => widget.onRecordVisit(child),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

class _ActiveFilterChipsRow extends StatelessWidget {
  const _ActiveFilterChipsRow({
    required this.filter,
    required this.onFilterChanged,
  });

  final EligibleChildrenRosterFilter filter;
  final ValueChanged<EligibleChildrenRosterFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (filter.status != EligibleChildrenRosterStatusFilter.all)
          _RemovableFilterChip(
            key: const Key('eligible_active_chip_status'),
            label: eligibleStatusFilterLabel(filter.status, l10n),
            onRemove: () => onFilterChanged(
              filter.copyWith(status: EligibleChildrenRosterStatusFilter.all),
            ),
          ),
        if (filter.urgency != EligibleChildrenUrgencyFilter.all)
          _RemovableFilterChip(
            key: const Key('eligible_active_chip_urgency'),
            label: eligibleUrgencyFilterLabel(filter.urgency, l10n),
            onRemove: () => onFilterChanged(
              filter.copyWith(urgency: EligibleChildrenUrgencyFilter.all),
            ),
          ),
        if (filter.vaccineName != null && filter.vaccineName!.isNotEmpty)
          _RemovableFilterChip(
            key: const Key('eligible_active_chip_vaccine'),
            label: filter.vaccineName!,
            onRemove: () =>
                onFilterChanged(filter.copyWith(clearVaccineName: true)),
          ),
        FTappable(
          key: const Key('eligible_active_filters_reset'),
          onPress: () => onFilterChanged(const EligibleChildrenRosterFilter()),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Text(
              l10n.commonReset,
              style: typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.ink,
                decoration: TextDecoration.underline,
                decorationColor: tokens.ink,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RemovableFilterChip extends StatelessWidget {
  const _RemovableFilterChip({
    super.key,
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Semantics(
      button: true,
      label: label,
      child: FTappable(
        onPress: onRemove,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: tokens.ochreSoft,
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
                label,
                style: typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.warnText,
                ),
              ),
              const SizedBox(width: 4),
              Icon(RemixIcons.close_line, size: 14, color: tokens.warnText),
            ],
          ),
        ),
      ),
    );
  }
}
