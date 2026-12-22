import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show OutlineInputBorder;
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../providers/overdue_providers.dart';

/// Scope identifier for the overdue Wilayah cascading picker state.
const kOverdueWilayahScope = 'overdue_roster_wilayah';

const double _kFilterControlHeight = 44;

/// Search & filter bar for the Overdue Outreach roster, matching `OverduePage.tsx`.
///
/// Displays:
/// 1. Search input (`Search child name or MRID...`) + Filter expand toggle
/// 2. 4-tab Overdue Range segmented bar (`All`, `< 1 Mo`, `1–3 Mo`, `> 3 Mo`)
/// 3. Expandable Sex, Vaccine, Facility, Evaluation Date, and Wilayah card
/// 4. Right-aligned `Clear Filters` action when any filter is active
class OverdueFilterBar extends ConsumerStatefulWidget {
  const OverdueFilterBar({
    super.key,
    required this.searchController,
    this.wilayahScope = kOverdueWilayahScope,
  });

  final TextEditingController searchController;
  final String wilayahScope;

  @override
  ConsumerState<OverdueFilterBar> createState() => _OverdueFilterBarState();
}

class _OverdueFilterBarState extends ConsumerState<OverdueFilterBar> {
  bool _showFilters = false;

  void _resetAllFilters() {
    widget.searchController.clear();
    ref.read(wilayahCascadeFamily(widget.wilayahScope).notifier).reset();
    ref.read(overdueFilterProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(overdueFilterProvider);
    final filterNotifier = ref.read(overdueFilterProvider.notifier);
    final facilities = ref.watch(myFacilitiesProvider).value ?? const [];
    final vaccines =
        ref.watch(catalogsProvider).value?.vaccines ?? const <Vaccine>[];

    final hasSearch = filter.search != null && filter.search!.trim().isNotEmpty;
    final hasSecondaryFilters =
        _showFilters ||
        filter.sex != null ||
        filter.vaccineName != null ||
        filter.facilityId != null ||
        filter.wilayahId != null ||
        filter.asOf != null;

    final hasActiveFilters =
        hasSearch ||
        filter.overdueRange != null ||
        filter.sex != null ||
        filter.vaccineName != null ||
        filter.facilityId != null ||
        filter.wilayahId != null ||
        filter.asOf != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Search + Filter Expand Toggle
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _OverdueSearchField(
                  controller: widget.searchController,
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
                key: const Key('overdue_filter_toggle_button'),
                active: hasSecondaryFilters,
                expanded: _showFilters,
                onTap: () => setState(() => _showFilters = !_showFilters),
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

        // 3. Expandable Sex, Vaccine, Facility, Evaluation Date, Wilayah Filters
        if (_showFilters) ...[
          const SizedBox(height: 16),
          AppSurfaceCard(
            key: const Key('overdue_advanced_filters_panel'),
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
                      child: _VaccineDropdown(
                        vaccines: vaccines,
                        selectedVaccineName: filter.vaccineName,
                        onChanged: filterNotifier.setVaccineName,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _FacilityDropdown(
                        facilities: facilities,
                        selectedFacilityId: filter.facilityId,
                        onChanged: filterNotifier.setFacilityId,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _EvaluationDateField(
                        value: filter.asOf,
                        onChanged: filterNotifier.setAsOf,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  context.l10n.overdueFilterWilayah,
                  style: typography.body.xs3.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tokens.inkMuted,
                  ),
                ),
                const SizedBox(height: 4),
                CascadingWilayahPicker(
                  scope: widget.wilayahScope,
                  keyPrefix: 'overdue_wilayah_picker_',
                  onChanged: (wilayah) =>
                      filterNotifier.setWilayahId(wilayah?.id),
                ),
              ],
            ),
          ),
        ],

        // 4. Clear Filters action
        if (hasActiveFilters) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FTappable(
              key: const Key('overdue_filter_clear_all'),
              onPress: _resetAllFilters,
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
                      context.l10n.commonClearFilters,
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
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final bg = active ? tokens.ochreSoft : tokens.surface;
    final fg = active ? tokens.warnText : tokens.ink;

    return FTooltip(
      tipBuilder: (context, _) => Text(l10n.overdueToggleFiltersTooltip),
      child: Semantics(
        button: true,
        toggled: expanded,
        label: l10n.overdueToggleFiltersTooltip,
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

class _SexDropdown extends StatelessWidget {
  const _SexDropdown({required this.selectedSex, required this.onChanged});

  final ChildSex? selectedSex;
  final ValueChanged<ChildSex?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final value = selectedSex?.toWire() ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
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
        KeyedSubtree(
          key: const Key('overdue_filter_sex_dropdown'),
          child: FSelect<String>(
            key: ValueKey('overdue_filter_sex_$value'),
            hint: l10n.scheduleStatusAll,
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
            items: {
              l10n.scheduleStatusAll: _allValue,
              ChildSex.male.localizedLabel(l10n): ChildSex.male.toWire(),
              ChildSex.female.localizedLabel(l10n): ChildSex.female.toWire(),
            },
          ),
        ),
      ],
    );
  }
}

class _VaccineDropdown extends StatelessWidget {
  const _VaccineDropdown({
    required this.vaccines,
    required this.selectedVaccineName,
    required this.onChanged,
  });

  final List<Vaccine> vaccines;
  final String? selectedVaccineName;
  final ValueChanged<String?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final value = selectedVaccineName ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.overdueFilterVaccine,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        KeyedSubtree(
          key: const Key('overdue_filter_vaccine_dropdown'),
          child: FSelect<String>(
            key: ValueKey('overdue_filter_vaccine_$value'),
            hint: l10n.overdueFilterAllVaccines,
            control: FSelectControl.managed(
              initial: value,
              onChange: (val) =>
                  onChanged(val == null || val == _allValue ? null : val),
            ),
            items: {
              l10n.overdueFilterAllVaccines: _allValue,
              for (final v in vaccines) v.name: v.name,
            },
          ),
        ),
      ],
    );
  }
}

class _FacilityDropdown extends StatelessWidget {
  const _FacilityDropdown({
    required this.facilities,
    required this.selectedFacilityId,
    required this.onChanged,
  });

  final List<Facility> facilities;
  final String? selectedFacilityId;
  final ValueChanged<String?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final value = selectedFacilityId ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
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
        KeyedSubtree(
          key: const Key('overdue_filter_facility_dropdown'),
          child: FSelect<String>(
            key: ValueKey('overdue_filter_facility_$value'),
            hint: l10n.overdueFilterAllAssigned,
            control: FSelectControl.managed(
              initial: value,
              onChange: (val) =>
                  onChanged(val == null || val == _allValue ? null : val),
            ),
            items: {
              l10n.overdueFilterAllAssigned: _allValue,
              for (final f in facilities) f.name: f.id,
            },
          ),
        ),
      ],
    );
  }
}

class _EvaluationDateField extends StatelessWidget {
  const _EvaluationDateField({required this.value, required this.onChanged});

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.overdueFilterEvaluationDate,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        AppDatePickerField(
          key: const Key('overdue_filter_as_of_field'),
          value: value,
          clearable: true,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
