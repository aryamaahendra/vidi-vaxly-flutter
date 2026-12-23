import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show OutlineInputBorder;
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../providers/overdue_providers.dart';
import 'overdue_filter_sheet.dart';

/// Scope identifier for the overdue Wilayah cascading picker state.
const kOverdueWilayahScope = 'overdue_roster_wilayah';

/// Search & filter bar for the Overdue Outreach roster.
///
/// Displays:
/// 1. Equal-height search input + Filter sheet button
/// 2. 4-tab Overdue Range segmented bar (`All`, `< 1 Mo`, `1–3 Mo`, `> 3 Mo`)
/// 3. Right-aligned `Clear Filters` action when any filter is active
class OverdueFilterBar extends ConsumerWidget {
  const OverdueFilterBar({
    super.key,
    required this.searchController,
    this.wilayahScope = kOverdueWilayahScope,
  });

  final TextEditingController searchController;
  final String wilayahScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(overdueFilterProvider);
    final filterNotifier = ref.read(overdueFilterProvider.notifier);

    final hasSearch = filter.search != null && filter.search!.trim().isNotEmpty;
    final hasSecondaryFilters =
        filter.sex != null ||
        filter.vaccineName != null ||
        filter.facilityId != null ||
        filter.wilayahId != null ||
        filter.asOf != null;
    final hasActiveFilters =
        hasSearch || filter.overdueRange != null || hasSecondaryFilters;

    void resetAllFilters() {
      searchController.clear();
      ref.read(wilayahCascadeFamily(wilayahScope).notifier).reset();
      filterNotifier.reset();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Search input + Filter sheet button (equal height)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(
                child: _OverdueSearchField(
                  controller: searchController,
                  onSubmitted: (val) {
                    final q = val.trim();
                    filterNotifier.setSearch(q.isEmpty ? null : q);
                  },
                  onCleared: () {
                    searchController.clear();
                    filterNotifier.setSearch(null);
                  },
                ),
              ),
              FTooltip(
                tipBuilder: (context, _) =>
                    Text(l10n.overdueToggleFiltersTooltip),
                child: FButton.icon(
                  key: const Key('overdue_filter_toggle_button'),
                  variant: hasSecondaryFilters ? .secondary : .outline,
                  size: .lg,
                  semanticsLabel: l10n.overdueToggleFiltersTooltip,
                  onPress: () => showOverdueFilterSheet(
                    context: context,
                    wilayahScope: wilayahScope,
                  ),
                  child: Icon(
                    RemixIcons.filter_3_line,
                    size: 18,
                    color: hasSecondaryFilters ? tokens.warnText : tokens.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Overdue Range Segmented Filter
        _OverdueRangeSegmentedTabs(
          selectedRange: filter.overdueRange,
          onChanged: filterNotifier.setOverdueRange,
        ),

        // 3. Clear Filters action
        if (hasActiveFilters) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FTappable(
              key: const Key('overdue_filter_clear_all'),
              onPress: resetAllFilters,
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(tokens.buttonRadius),
                  border: Border.all(
                    color: tokens.borderColor,
                    width: tokens.borderWidth,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(RemixIcons.close_line, size: 14, color: tokens.ink),
                    const SizedBox(width: 6),
                    Text(
                      l10n.commonClearFilters,
                      style: typography.body.xs2.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _OverdueSearchField extends StatelessWidget {
  const _OverdueSearchField({
    required this.controller,
    required this.onSubmitted,
    required this.onCleared,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCleared;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return FTextField(
          key: const Key('overdue_search_input'),
          size: .lg,
          control: FTextFieldControl.managed(controller: controller),
          hint: context.l10n.overdueSearchHint,
          textInputAction: TextInputAction.search,
          style: .delta(
            border: .delta([
              .all(
                OutlineInputBorder(
                  borderSide: BorderSide(
                    color: tokens.borderColor,
                    width: tokens.borderWidth,
                  ),
                  borderRadius: BorderRadius.circular(tokens.buttonRadius),
                ),
              ),
            ]),
          ),
          prefixBuilder: (context, style, variants) => Padding(
            padding: const EdgeInsets.only(left: 12, right: 6),
            child: Icon(
              RemixIcons.search_line,
              color: tokens.inkMuted,
              size: 16,
            ),
          ),
          suffixBuilder: hasText
              ? (context, style, variants) => FTooltip(
                  tipBuilder: (context, _) =>
                      Text(context.l10n.commonClearSearch),
                  child: FButton.icon(
                    key: const Key('overdue_search_clear_button'),
                    variant: .ghost,
                    onPress: onCleared,
                    child: Icon(
                      RemixIcons.close_line,
                      color: tokens.inkMuted,
                      size: 16,
                    ),
                  ),
                )
              : null,
          onSubmit: onSubmitted,
        );
      },
    );
  }
}

class _OverdueRangeSegmentedTabs extends StatelessWidget {
  const _OverdueRangeSegmentedTabs({
    required this.selectedRange,
    required this.onChanged,
  });

  final OverdueRange? selectedRange;
  final ValueChanged<OverdueRange?> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    final tabs = <(OverdueRange?, String, Key)>[
      (null, l10n.scheduleStatusAll, const Key('filter_chip_range_all')),
      (
        OverdueRange.under1Month,
        l10n.overdueRangeShortUnder1Month,
        const Key('filter_chip_range_under_1_month'),
      ),
      (
        OverdueRange.oneToThreeMonths,
        l10n.overdueRangeShort1To3Months,
        const Key('filter_chip_range_1_to_3_months'),
      ),
      (
        OverdueRange.overThreeMonths,
        l10n.overdueRangeShortOver3Months,
        const Key('filter_chip_range_over_3_months'),
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: _RangeTabButton(
                key: tabs[i].$3,
                label: tabs[i].$2,
                selected: selectedRange == tabs[i].$1,
                onTap: () => onChanged(tabs[i].$1),
                typography: typography,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RangeTabButton extends StatelessWidget {
  const _RangeTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.typography,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final FTypography typography;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: FTappable(
        onPress: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? tokens.surface
                : tokens.surface.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(tokens.innerRadius),
            border: selected
                ? Border.all(color: tokens.borderColor, width: 1)
                : null,
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: typography.body.xs3.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: selected ? tokens.ink : tokens.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
