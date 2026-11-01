import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../providers/overdue_providers.dart';

/// Scope identifier for the overdue Wilayah cascading picker state.
const kOverdueWilayahScope = 'overdue_roster_wilayah';

/// Filter chips, dropdowns, Wilayah picker, and search bar for Overdue Outreach Roster.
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
  bool _isWilayahExpanded = false;

  void _onWilayahChanged(String? wilayahId) {
    ref.read(overdueFilterProvider.notifier).setWilayahId(wilayahId);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(overdueFilterProvider);
    final filterNotifier = ref.read(overdueFilterProvider.notifier);
    final facilitiesAsync = ref.watch(myFacilitiesProvider);
    final catalogsAsync = ref.watch(catalogsProvider);

    final hasActiveFilters =
        (filter.search != null && filter.search!.trim().isNotEmpty) ||
        filter.overdueRange != null ||
        filter.vaccineName != null ||
        filter.facilityId != null ||
        filter.wilayahId != null ||
        filter.sex != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search text field
        TextField(
          key: const Key('overdue_search_input'),
          controller: widget.searchController,
          decoration: InputDecoration(
            hintText: 'Search by child name or Medical Record ID...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: widget.searchController.text.isNotEmpty
                ? IconButton(
                    key: const Key('overdue_search_clear_button'),
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      widget.searchController.clear();
                      filterNotifier.setSearch(null);
                    },
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          onSubmitted: (val) {
            filterNotifier.setSearch(val.trim().isEmpty ? null : val.trim());
          },
        ),
        const SizedBox(height: 12),

        // Filter chips and dropdowns wrapped in Wrap to prevent RenderFlex overflow
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Overdue Range FilterChips
            Text('Overdue Range:', style: theme.textTheme.labelMedium),
            FilterChip(
              key: const Key('filter_chip_range_all'),
              label: const Text('All'),
              selected: filter.overdueRange == null,
              onSelected: (_) => filterNotifier.setOverdueRange(null),
            ),
            FilterChip(
              key: const Key('filter_chip_range_under_1_month'),
              label: Text(OverdueRange.under1Month.label),
              selected: filter.overdueRange == OverdueRange.under1Month,
              onSelected: (_) =>
                  filterNotifier.setOverdueRange(OverdueRange.under1Month),
            ),
            FilterChip(
              key: const Key('filter_chip_range_1_to_3_months'),
              label: Text(OverdueRange.oneToThreeMonths.label),
              selected: filter.overdueRange == OverdueRange.oneToThreeMonths,
              onSelected: (_) =>
                  filterNotifier.setOverdueRange(OverdueRange.oneToThreeMonths),
            ),
            FilterChip(
              key: const Key('filter_chip_range_over_3_months'),
              label: Text(OverdueRange.overThreeMonths.label),
              selected: filter.overdueRange == OverdueRange.overThreeMonths,
              onSelected: (_) =>
                  filterNotifier.setOverdueRange(OverdueRange.overThreeMonths),
            ),

            const SizedBox(width: 8),

            // Sex FilterChips
            Text('Sex:', style: theme.textTheme.labelMedium),
            FilterChip(
              key: const Key('filter_chip_sex_all'),
              label: const Text('All'),
              selected: filter.sex == null,
              onSelected: (_) => filterNotifier.setSex(null),
            ),
            FilterChip(
              key: const Key('filter_chip_sex_male'),
              label: const Text('Male'),
              selected: filter.sex == ChildSex.male,
              onSelected: (_) => filterNotifier.setSex(ChildSex.male),
            ),
            FilterChip(
              key: const Key('filter_chip_sex_female'),
              label: const Text('Female'),
              selected: filter.sex == ChildSex.female,
              onSelected: (_) => filterNotifier.setSex(ChildSex.female),
            ),

            const SizedBox(width: 8),

            // Vaccine Dropdown
            catalogsAsync.maybeWhen(
              data: (catalogs) {
                if (catalogs.vaccines.isEmpty) return const SizedBox.shrink();
                return Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Vaccine:', style: theme.textTheme.labelMedium),
                      const SizedBox(width: 4),
                      Flexible(
                        child: DropdownButton<String?>(
                          key: const Key('overdue_filter_vaccine_dropdown'),
                          value: filter.vaccineName,
                          isExpanded: true,
                          hint: const Text('All Vaccines'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'All Vaccines',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...catalogs.vaccines.map(
                              (v) => DropdownMenuItem<String?>(
                                value: v.name,
                                child: Text(
                                  v.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) =>
                              filterNotifier.setVaccineName(val),
                        ),
                      ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            const SizedBox(width: 8),

            // Facility Dropdown
            facilitiesAsync.maybeWhen(
              data: (facilities) {
                if (facilities.isEmpty) return const SizedBox.shrink();
                return Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Facility:', style: theme.textTheme.labelMedium),
                      const SizedBox(width: 4),
                      Flexible(
                        child: DropdownButton<String?>(
                          key: const Key('overdue_filter_facility_dropdown'),
                          value: filter.facilityId,
                          isExpanded: true,
                          hint: const Text('All Assigned'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'All Assigned',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...facilities.map(
                              (f) => DropdownMenuItem<String?>(
                                value: f.id,
                                child: Text(
                                  f.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) => filterNotifier.setFacilityId(val),
                        ),
                      ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            const SizedBox(width: 8),

            // Wilayah Toggle ActionChip
            ActionChip(
              key: const Key('overdue_filter_wilayah_toggle_button'),
              avatar: Icon(
                _isWilayahExpanded
                    ? Icons.keyboard_arrow_up
                    : Icons.location_on_outlined,
                size: 16,
              ),
              label: Text(
                filter.wilayahId != null
                    ? 'Wilayah: Selected'
                    : 'Filter Wilayah',
              ),
              onPressed: () {
                setState(() {
                  _isWilayahExpanded = !_isWilayahExpanded;
                });
              },
            ),

            // Clear all filters if any active
            if (hasActiveFilters)
              ActionChip(
                key: const Key('overdue_filter_clear_all'),
                avatar: const Icon(Icons.clear, size: 16),
                label: const Text('Clear Filters'),
                onPressed: () {
                  widget.searchController.clear();
                  ref
                      .read(wilayahCascadeFamily(widget.wilayahScope).notifier)
                      .reset();
                  filterNotifier.reset();
                },
              ),
          ],
        ),

        // Expandable Wilayah selection panel
        if (_isWilayahExpanded) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filter by Wilayah (Administrative Area)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: 'Close Wilayah Filter',
                      onPressed: () {
                        setState(() {
                          _isWilayahExpanded = false;
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CascadingWilayahPicker(
                  scope: widget.wilayahScope,
                  keyPrefix: 'overdue_wilayah_picker_',
                  onChanged: (wilayah) {
                    _onWilayahChanged(wilayah?.id);
                  },
                ),
                if (filter.wilayahId != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('overdue_clear_wilayah_button'),
                      icon: const Icon(Icons.clear, size: 14),
                      label: const Text('Clear Wilayah Filter'),
                      onPressed: () {
                        ref
                            .read(
                              wilayahCascadeFamily(widget.wilayahScope)
                                  .notifier,
                            )
                            .reset();
                        _onWilayahChanged(null);
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
