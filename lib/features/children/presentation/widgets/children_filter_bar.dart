import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show OutlineInputBorder;
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../providers/children_providers.dart';
import 'children_filter_sheet.dart';

/// Scope identifier for the Children roster Wilayah cascading picker state.
const String kChildrenWilayahScope = 'children_roster_wilayah';

/// Search & filter bar for the Children roster.
///
/// Displays:
/// 1. 4-tab Immunization Status segmented bar (`All`, `Overdue`, `Up to Date`, `Complete`)
/// 2. Equal-height search input + Filter sheet button + optional Register button
/// 3. Showing count + `Clear Filters` action
class ChildrenFilterBar extends ConsumerWidget {
  const ChildrenFilterBar({
    super.key,
    required this.searchController,
    this.shownCount,
    this.totalCount,
    this.wilayahScope = kChildrenWilayahScope,
    this.onRegisterChild,
  });

  final TextEditingController searchController;
  final int? shownCount;
  final int? totalCount;
  final String wilayahScope;
  final VoidCallback? onRegisterChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);

    final hasSearch = filter.search != null && filter.search!.trim().isNotEmpty;
    final activeSecondaryCount = [
      filter.sex,
      filter.facilityId,
      filter.wilayahId,
    ].where((v) => v != null).length;
    final hasSecondaryFilters = activeSecondaryCount > 0;
    final anyActive =
        hasSearch || filter.immunizationStatus != null || hasSecondaryFilters;

    void resetAllFilters() {
      searchController.clear();
      ref.read(wilayahCascadeFamily(wilayahScope).notifier).reset();
      filterNotifier.reset();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Immunization Status Filter segmented tablist
        _StatusSegmentedTabs(
          selectedStatus: filter.immunizationStatus,
          onChanged: filterNotifier.setImmunizationStatus,
        ),
        const SizedBox(height: 16),

        // 2. Search input + Filter sheet button + Register button (equal height)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(
                child: _ChildrenSearchField(
                  controller: searchController,
                  hintText: l10n.childrenSearchHint,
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
                tipBuilder: (context, _) => Text(l10n.childrenToggleFilters),
                child: FButton.icon(
                  key: const Key('children_filter_toggle_button'),
                  variant: hasSecondaryFilters ? .secondary : .outline,
                  size: .lg,
                  semanticsLabel: l10n.childrenToggleFilters,
                  onPress: () => showChildrenFilterSheet(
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
              if (onRegisterChild != null)
                FTooltip(
                  tipBuilder: (context, _) =>
                      Text(l10n.homeQuickActionRegisterChild),
                  child: FButton.icon(
                    key: const Key('register_child_button'),
                    variant: .primary,
                    size: .lg,
                    semanticsLabel: l10n.homeQuickActionRegisterChild,
                    onPress: onRegisterChild!,
                    child: const Icon(RemixIcons.user_add_line, size: 18),
                  ),
                ),
            ],
          ),
        ),

        // 3. Showing count & Clear Filters row
        if (totalCount != null || anyActive) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (totalCount != null)
                Flexible(
                  child: Text(
                    l10n.childrenShowingCount(shownCount ?? 0, totalCount!),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      color: tokens.inkMuted,
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              if (anyActive)
                FTappable(
                  key: const Key('children_filter_clear_all'),
                  onPress: resetAllFilters,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            RemixIcons.close_line,
                            size: 14,
                            color: tokens.ink,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.commonClearFilters,
                            style: typography.body.xs2.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.ink,
                              decoration: TextDecoration.underline,
                              decorationColor: tokens.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _ChildrenSearchField extends StatelessWidget {
  const _ChildrenSearchField({
    required this.controller,
    required this.onSubmitted,
    required this.onCleared,
    required this.hintText,
  });

  final TextEditingController controller;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onCleared;
  final String hintText;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final hasText = value.text.isNotEmpty;
        return FTextField(
          key: const Key('children_search_input'),
          size: .lg,
          control: FTextFieldControl.managed(controller: controller),
          hint: hintText,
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
                    key: const Key('children_search_clear_button'),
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

class _StatusSegmentedTabs extends StatelessWidget {
  const _StatusSegmentedTabs({
    required this.selectedStatus,
    required this.onChanged,
  });

  final ChildOverallStatus? selectedStatus;
  final ValueChanged<ChildOverallStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    final tabs = <(ChildOverallStatus?, String, Key)>[
      (null, l10n.scheduleStatusAll, const Key('status_tab_all')),
      (
        ChildOverallStatus.overdue,
        l10n.immunizationStatusOverdue,
        const Key('status_tab_overdue'),
      ),
      (
        ChildOverallStatus.upToDate,
        l10n.immunizationStatusUpToDate,
        const Key('status_tab_up_to_date'),
      ),
      (
        ChildOverallStatus.completeForAge,
        l10n.immunizationStatusCompleteShort,
        const Key('status_tab_complete'),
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final useTwoRows = constraints.maxWidth < 400 || textScale >= 1.2;

          if (useTwoRows) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _StatusTabButton(
                        key: tabs[0].$3,
                        label: tabs[0].$2,
                        selected: selectedStatus == tabs[0].$1,
                        onTap: () => onChanged(tabs[0].$1),
                        typography: typography,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _StatusTabButton(
                        key: tabs[1].$3,
                        label: tabs[1].$2,
                        selected: selectedStatus == tabs[1].$1,
                        onTap: () => onChanged(tabs[1].$1),
                        typography: typography,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: _StatusTabButton(
                        key: tabs[2].$3,
                        label: tabs[2].$2,
                        selected: selectedStatus == tabs[2].$1,
                        onTap: () => onChanged(tabs[2].$1),
                        typography: typography,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _StatusTabButton(
                        key: tabs[3].$3,
                        label: tabs[3].$2,
                        selected: selectedStatus == tabs[3].$1,
                        onTap: () => onChanged(tabs[3].$1),
                        typography: typography,
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: _StatusTabButton(
                    key: tabs[i].$3,
                    label: tabs[i].$2,
                    selected: selectedStatus == tabs[i].$1,
                    onTap: () => onChanged(tabs[i].$1),
                    typography: typography,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StatusTabButton extends StatelessWidget {
  const _StatusTabButton({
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
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? tokens.surface
                : tokens.surface.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(16),
            border: selected
                ? Border.all(color: tokens.borderColor, width: 1)
                : null,
          ),
          child: Text(
            label,
            maxLines: 2,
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
