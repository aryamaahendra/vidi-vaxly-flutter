import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../providers/children_providers.dart';

/// Scope identifier for the Children roster Wilayah cascading picker state.
const String kChildrenWilayahScope = 'children_roster_wilayah';

const double _kFilterControlHeight = 48;

/// Search & filter bar for the Children roster.
///
/// Displays a single search input paired with a same-height Filters trigger
/// that opens a modal filter studio bottom sheet, plus removable active filter
/// chips below when any filter is applied.
class ChildrenFilterBar extends ConsumerWidget {
  const ChildrenFilterBar({
    super.key,
    required this.searchController,
    this.totalCount,
    this.wilayahScope = kChildrenWilayahScope,
  });

  final TextEditingController searchController;
  final int? totalCount;
  final String wilayahScope;

  void _openFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _FilterStudioBottomSheet(
        searchController: searchController,
        wilayahScope: wilayahScope,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final facilities = ref.watch(myFacilitiesProvider).value ?? const [];

    final filterCount = _countActiveFilters(filter, includeSearch: false);
    final anyActive = _countActiveFilters(filter, includeSearch: true) > 0;

    String? facilityName;
    if (filter.facilityId != null) {
      for (final f in facilities) {
        if (f.id == filter.facilityId) {
          facilityName = f.name;
          break;
        }
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Single-row search input + equal-height Filters trigger
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _ChildrenSearchField(
                  controller: searchController,
                  hintText: 'Search children by name, NIK, or MRID...',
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
              const SizedBox(width: 10),
              _PlushFilterButton(
                key: const Key('bottom_sheet_filter_button'),
                label: 'Filters',
                icon: Icons.tune_rounded,
                selected: filterCount > 0,
                badgeCount: filterCount,
                onTap: () => _openFilterSheet(context),
              ),
            ],
          ),
        ),

        // Active filter chips strip (shown when filters or totalCount exist)
        if (anyActive || totalCount != null) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (totalCount != null)
                Text(
                  '$totalCount results',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.inkMuted,
                  ),
                ),
              if (filter.immunizationStatus != null)
                InputChip(
                  label: Text(_statusLabel(filter.immunizationStatus)),
                  onDeleted: () => filterNotifier.setImmunizationStatus(null),
                ),
              if (filter.sex != null)
                InputChip(
                  label: Text('Sex: ${_sexLabel(filter.sex)}'),
                  onDeleted: () => filterNotifier.setSex(null),
                ),
              if (filter.facilityId != null)
                InputChip(
                  label: Text(facilityName ?? 'Facility'),
                  onDeleted: () => filterNotifier.setFacilityId(null),
                ),
              if (filter.wilayahId != null)
                InputChip(
                  label: const Text('Wilayah'),
                  onDeleted: () {
                    ref
                        .read(wilayahCascadeFamily(wilayahScope).notifier)
                        .reset();
                    filterNotifier.setWilayahId(null);
                  },
                ),
              if (anyActive)
                ActionChip(
                  key: const Key('children_filter_clear_all'),
                  avatar: const Icon(Icons.close_rounded, size: 15),
                  label: const Text('Clear all'),
                  onPressed: () =>
                      _resetAllFilters(ref, searchController, wilayahScope),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

int _countActiveFilters(
  ChildrenFilterState filter, {
  bool includeSearch = false,
}) {
  var count = 0;
  if (includeSearch &&
      filter.search != null &&
      filter.search!.trim().isNotEmpty) {
    count++;
  }
  if (filter.sex != null) count++;
  if (filter.immunizationStatus != null) count++;
  if (filter.facilityId != null) count++;
  if (filter.wilayahId != null) count++;
  return count;
}

void _resetAllFilters(
  WidgetRef ref,
  TextEditingController searchController,
  String wilayahScope,
) {
  searchController.clear();
  ref.read(wilayahCascadeFamily(wilayahScope).notifier).reset();
  ref.read(childrenFilterProvider.notifier).reset();
}

String _statusLabel(ChildOverallStatus? status) {
  return switch (status) {
    null => 'All',
    ChildOverallStatus.upToDate => 'Up to Date',
    ChildOverallStatus.completeForAge => 'Complete for Age',
    ChildOverallStatus.overdue => 'Overdue',
  };
}

String _sexLabel(ChildSex? sex) {
  return switch (sex) {
    null => 'All',
    ChildSex.male => 'Male',
    ChildSex.female => 'Female',
  };
}

class _ChildrenSearchField extends StatelessWidget {
  const _ChildrenSearchField({
    required this.controller,
    required this.onSubmitted,
    required this.onCleared,
    this.hintText = 'Search name, NIK, or MRID...',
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
        return ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _kFilterControlHeight),
          child: TextField(
            key: const Key('children_search_input'),
            controller: controller,
            textInputAction: TextInputAction.search,
            textAlignVertical: TextAlignVertical.center,
            decoration: InputDecoration(
              isDense: true,
              constraints: const BoxConstraints(
                minHeight: _kFilterControlHeight,
              ),
              hintText: hintText,
              filled: true,
              fillColor: tokens.inputBg,
              prefixIcon: Icon(
                Icons.search_rounded,
                color: tokens.inkMuted,
                size: 20,
              ),
              suffixIcon: hasText
                  ? IconButton(
                      key: const Key('children_search_clear_button'),
                      tooltip: 'Clear search',
                      icon: Icon(
                        Icons.close_rounded,
                        color: tokens.inkMuted,
                        size: 18,
                      ),
                      onPressed: onCleared,
                    )
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            onSubmitted: onSubmitted,
          ),
        );
      },
    );
  }
}

class _PlushFilterButton extends StatelessWidget {
  const _PlushFilterButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
    this.badgeCount = 0,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool selected;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final bg = selected ? tokens.primarySoft : tokens.surface;
    final fg = selected ? tokens.primarySoftText : tokens.ink;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(tokens.inputRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(tokens.inputRadius),
        child: Container(
          constraints: const BoxConstraints(minHeight: _kFilterControlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.inputRadius),
            border: Border.all(
              color: selected ? tokens.borderStrong : tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.accent,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: tokens.borderStrong, width: 1),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: tokens.onAccent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterStudioBottomSheet extends ConsumerWidget {
  const _FilterStudioBottomSheet({
    required this.searchController,
    required this.wilayahScope,
  });

  final TextEditingController searchController;
  final String wilayahScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final facilitiesAsync = ref.watch(myFacilitiesProvider);

    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.85;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tokens.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Filter Children',
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _resetAllFilters(
                          ref,
                          searchController,
                          wilayahScope,
                        ),
                        child: const Text('Reset all'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Immunization Status',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tokens.inkMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _QuickStatusStrip(
                      selectedStatus: filter.immunizationStatus,
                      onChanged: filterNotifier.setImmunizationStatus,
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'Sex',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tokens.inkMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _SexSegmentedRow(
                        selectedSex: filter.sex,
                        onChanged: filterNotifier.setSex,
                      ),
                    ),
                    const SizedBox(height: 16),

                    facilitiesAsync.maybeWhen(
                      data: (facilities) {
                        if (facilities.isEmpty) return const SizedBox.shrink();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _PlushFacilityDropdown(
                              facilities: facilities,
                              selectedFacilityId: filter.facilityId,
                              onChanged: filterNotifier.setFacilityId,
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                      orElse: () => const SizedBox.shrink(),
                    ),

                    Text(
                      'Wilayah',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: tokens.inkMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    CascadingWilayahPicker(
                      scope: wilayahScope,
                      keyPrefix: 'children_sheet_wilayah_picker_',
                      onChanged: (w) => filterNotifier.setWilayahId(w?.id),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickStatusStrip extends StatelessWidget {
  const _QuickStatusStrip({
    required this.selectedStatus,
    required this.onChanged,
  });

  final ChildOverallStatus? selectedStatus;
  final ValueChanged<ChildOverallStatus?> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final statusColors =
        Theme.of(context).extension<ClinicalStatusColors>() ??
        ClinicalStatusColors.fromTokens(tokens);

    final options = <(ChildOverallStatus?, String, Key, Color?, Color?)>[
      (null, 'All', const Key('filter_chip_status_all'), null, null),
      (
        ChildOverallStatus.upToDate,
        'Up to Date',
        const Key('filter_chip_status_up_to_date'),
        statusColors.upToDateContainer,
        statusColors.onUpToDateContainer,
      ),
      (
        ChildOverallStatus.completeForAge,
        'Complete for Age',
        const Key('filter_chip_status_complete'),
        tokens.skySoft,
        tokens.skyText,
      ),
      (
        ChildOverallStatus.overdue,
        'Overdue',
        const Key('filter_chip_status_overdue'),
        statusColors.overdueContainer,
        statusColors.onOverdueContainer,
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final (status, label, key, selBg, selFg) = opt;
        final selected = selectedStatus == status;
        final bg = selected ? (selBg ?? tokens.primarySoft) : tokens.surface;
        final fg = selected ? (selFg ?? tokens.primarySoftText) : tokens.ink;

        return Material(
          color: bg,
          borderRadius: BorderRadius.circular(tokens.badgeRadius),
          child: InkWell(
            key: key,
            onTap: () => onChanged(status),
            borderRadius: BorderRadius.circular(tokens.badgeRadius),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(tokens.badgeRadius),
                border: Border.all(
                  color: selected ? tokens.borderStrong : tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: fg,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _SexSegmentedRow extends StatelessWidget {
  const _SexSegmentedRow({required this.selectedSex, required this.onChanged});

  final ChildSex? selectedSex;
  final ValueChanged<ChildSex?> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final options = <(ChildSex?, String, Key)>[
      (null, 'All', const Key('filter_chip_sex_all')),
      (ChildSex.male, 'Male', const Key('filter_chip_sex_male')),
      (ChildSex.female, 'Female', const Key('filter_chip_sex_female')),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.badgeRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: options.map((opt) {
          final (sex, label, key) = opt;
          final isSelected = selectedSex == sex;
          return GestureDetector(
            key: key,
            onTap: () => onChanged(sex),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? tokens.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.badgeRadius - 3),
                border: isSelected
                    ? Border.all(color: tokens.borderStrong, width: 1.25)
                    : null,
              ),
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: isSelected ? tokens.ink : tokens.inkMuted,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PlushFacilityDropdown extends StatelessWidget {
  const _PlushFacilityDropdown({
    required this.facilities,
    required this.selectedFacilityId,
    required this.onChanged,
  });

  final List<Facility> facilities;
  final String? selectedFacilityId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeValue = facilities.any((f) => f.id == selectedFacilityId)
        ? selectedFacilityId
        : null;

    return DropdownButtonFormField<String?>(
      key: const Key('children_filter_facility_dropdown'),
      initialValue: safeValue,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Facility',
        prefixIcon: Icon(Icons.local_hospital_outlined, size: 18),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('All Facilities'),
        ),
        ...facilities.map(
          (f) => DropdownMenuItem<String?>(
            value: f.id,
            child: Text(f.name, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
      onChanged: onChanged,
    );
  }
}
