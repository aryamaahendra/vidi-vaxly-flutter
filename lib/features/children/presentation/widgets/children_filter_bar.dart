import 'package:material_ui/material_ui.dart' show OutlineInputBorder;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../providers/children_providers.dart';

/// Scope identifier for the Children roster Wilayah cascading picker state.
const String kChildrenWilayahScope = 'children_roster_wilayah';

const double _kFilterControlHeight = 48;

/// Search & filter bar for the Children roster, matching `ChildrenPage.tsx`.
///
/// Displays:
/// 1. Search input + inline filter toggle button
/// 2. 4-tab Immunization Status segmented bar (`All`, `Overdue`, `Up to Date`, `Complete`)
/// 3. Expandable Sex, Facility & Wilayah card
/// 4. Showing count + `Clear Filters` action
class ChildrenFilterBar extends ConsumerStatefulWidget {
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
  ConsumerState<ChildrenFilterBar> createState() => _ChildrenFilterBarState();
}

class _ChildrenFilterBarState extends ConsumerState<ChildrenFilterBar> {
  bool _showAdvancedFilters = false;

  void _resetAllFilters() {
    widget.searchController.clear();
    ref.read(wilayahCascadeFamily(widget.wilayahScope).notifier).reset();
    ref.read(childrenFilterProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final facilitiesAsync = ref.watch(myFacilitiesProvider);

    final hasSearch = filter.search != null && filter.search!.trim().isNotEmpty;
    final hasSecondaryFilters =
        _showAdvancedFilters ||
        filter.sex != null ||
        filter.facilityId != null ||
        filter.wilayahId != null;
    final anyActive =
        hasSearch ||
        filter.sex != null ||
        filter.immunizationStatus != null ||
        filter.facilityId != null ||
        filter.wilayahId != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Immunization Status Filter segmented tablist
        _StatusSegmentedTabs(
          selectedStatus: filter.immunizationStatus,
          onChanged: filterNotifier.setImmunizationStatus,
        ),
        const SizedBox(height: 16),

        // 2. Search by Name, NIK, or MRID + Filter toggle + Register button
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ChildrenSearchField(
                  controller: widget.searchController,
                  hintText: l10n.childrenSearchHint,
                  onSubmitted: (val) {
                    final q = val.trim();
                    filterNotifier.setSearch(q.isEmpty ? null : q);
                  },
                  onCleared: () {
                    widget.searchController.clear();
                    filterNotifier.setSearch(null);
                  },
                ),
              ),
              const SizedBox(width: 8),
              _FilterToggleButton(
                key: const Key('children_filter_toggle_button'),
                active: hasSecondaryFilters,
                expanded: _showAdvancedFilters,
                onTap: () => setState(
                  () => _showAdvancedFilters = !_showAdvancedFilters,
                ),
              ),
              if (widget.onRegisterChild != null) ...[
                const SizedBox(width: 8),
                _RegisterChildButton(
                  key: const Key('register_child_button'),
                  onTap: widget.onRegisterChild!,
                ),
              ],
            ],
          ),
        ),

        // 3. Expandable Sex, Facility & Wilayah Filters
        if (_showAdvancedFilters) ...[
          const SizedBox(height: 16),
          AppSurfaceCard(
            key: const Key('children_advanced_filters_panel'),
            padding: const EdgeInsets.all(14),
            color: tokens.surface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _SexDropdown(
                        selectedSex: filter.sex,
                        onChanged: filterNotifier.setSex,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FacilityDropdown(
                        facilitiesAsync: facilitiesAsync,
                        selectedFacilityId: filter.facilityId,
                        onChanged: filterNotifier.setFacilityId,
                        onRetry: () => ref.invalidate(myFacilitiesProvider),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.overdueFilterWilayah,
                  style: typography.body.xs3.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tokens.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                CascadingWilayahPicker(
                  scope: widget.wilayahScope,
                  keyPrefix: 'children_roster_wilayah_',
                  onChanged: (w) => filterNotifier.setWilayahId(w?.id),
                ),
              ],
            ),
          ),
        ],

        // 4. Showing count & Clear Filters row
        if (widget.totalCount != null || anyActive) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (widget.totalCount != null)
                Flexible(
                  child: Text(
                    l10n.childrenShowingCount(
                      widget.shownCount ?? 0,
                      widget.totalCount!,
                    ),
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
                  onPress: _resetAllFilters,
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

class _FilterToggleButton extends StatelessWidget {
  const _FilterToggleButton({
    super.key,
    required this.active,
    required this.expanded,
    required this.onTap,
  });

  final bool active;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final bg = active ? tokens.ochreSoft : tokens.surface;
    final fg = active ? tokens.warnText : tokens.ink;

    return FTooltip(
      tipBuilder: (context, _) => Text(l10n.childrenToggleFilters),
      child: Semantics(
        button: true,
        toggled: expanded,
        label: l10n.childrenToggleFilters,
        child: FTappable(
          onPress: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: _kFilterControlHeight,
              minHeight: _kFilterControlHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              border: Border.all(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
            ),
            child: Icon(RemixIcons.filter_3_line, size: 18, color: fg),
          ),
        ),
      ),
    );
  }
}

class _RegisterChildButton extends StatelessWidget {
  const _RegisterChildButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return FTooltip(
      tipBuilder: (context, _) => Text(l10n.homeQuickActionRegisterChild),
      child: Semantics(
        button: true,
        label: l10n.homeQuickActionRegisterChild,
        child: FTappable(
          onPress: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minWidth: _kFilterControlHeight,
              minHeight: _kFilterControlHeight,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tokens.primary,
              borderRadius: BorderRadius.circular(tokens.buttonRadius),
              border: Border.all(
                color: tokens.borderStrong,
                width: tokens.borderWidth,
              ),
            ),
            child: Icon(
              RemixIcons.user_add_line,
              size: 18,
              color: tokens.onPrimary,
            ),
          ),
        ),
      ),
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
          // Switch to two rows when narrow or scaled so labels like "Sesuai Jadwal" never truncate.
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

class _SexDropdown extends StatelessWidget {
  const _SexDropdown({required this.selectedSex, required this.onChanged});

  final ChildSex? selectedSex;
  final ValueChanged<ChildSex?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final value = selectedSex?.toWire() ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.overdueFilterSex,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        FSelect<String>(
          key: ValueKey('children_filter_sex_${value}_${l10n.localeName}'),
          control: FSelectControl.managed(
            initial: value,
            onChange: (val) {
              if (val == null || val == _allValue) {
                onChanged(null);
              } else {
                onChanged(ChildSex.fromString(val));
              }
            },
          ),
          hint: l10n.scheduleStatusAll,
          items: {
            l10n.scheduleStatusAll: _allValue,
            ChildSex.male.localizedLabel(l10n): ChildSex.male.toWire(),
            ChildSex.female.localizedLabel(l10n): ChildSex.female.toWire(),
          },
        ),
      ],
    );
  }
}

class _FacilityDropdown extends StatelessWidget {
  const _FacilityDropdown({
    required this.facilitiesAsync,
    required this.selectedFacilityId,
    required this.onChanged,
    required this.onRetry,
  });

  final AsyncValue<List<Facility>> facilitiesAsync;
  final String? selectedFacilityId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;

  static const _allValue = '__all__';

  Map<String, String> _buildItems(
    List<Facility> facilities,
    String allLabel,
    String Function(String id) fallbackLabel,
  ) {
    final nameCounts = <String, int>{};
    for (final f in facilities) {
      nameCounts[f.name] = (nameCounts[f.name] ?? 0) + 1;
    }

    final items = <String, String>{allLabel: _allValue};
    for (final f in facilities) {
      final isDuplicate = (nameCounts[f.name] ?? 0) > 1;
      final suffix = f.wilayah?.name ?? f.id;
      final label = isDuplicate ? '${f.name} ($suffix)' : f.name;
      // Guarantee unique map keys even if both name and suffix match.
      final uniqueLabel = items.containsKey(label) ? '$label [${f.id}]' : label;
      items[uniqueLabel] = f.id;
    }

    if (selectedFacilityId != null &&
        !items.values.contains(selectedFacilityId)) {
      items[fallbackLabel(selectedFacilityId!)] = selectedFacilityId!;
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final facilities = facilitiesAsync.value ?? const [];
    final safeValue = selectedFacilityId ?? _allValue;
    final items = _buildItems(
      facilities,
      l10n.overdueFilterAllAssigned,
      l10n.childrenFacilitySelectedFallback,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.overdueFilterFacility,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        FSelect<String>(
          key: ValueKey(
            'children_filter_facility_${safeValue}_${facilities.length}_${l10n.localeName}',
          ),
          control: FSelectControl.managed(
            initial: safeValue,
            onChange: (val) =>
                onChanged(val == null || val == _allValue ? null : val),
          ),
          hint: facilitiesAsync.isLoading
              ? l10n.wilayahLoadingOptions
              : l10n.overdueFilterAllAssigned,
          items: items,
        ),
        if (facilitiesAsync.hasError) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.childrenFacilityLoadError,
                style: typography.body.xs3.copyWith(color: tokens.crimson),
              ),
              FTappable(
                key: const Key('children_filter_facility_retry'),
                onPress: onRetry,
                child: Text(
                  l10n.commonRetry,
                  style: typography.body.xs3.copyWith(
                    color: tokens.tealDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ] else if (facilitiesAsync.hasValue && facilities.isEmpty) ...[
          const SizedBox(height: 4),
          Text(
            l10n.childrenFacilityEmpty,
            style: typography.body.xs3.copyWith(color: tokens.inkMuted),
          ),
        ],
      ],
    );
  }
}
