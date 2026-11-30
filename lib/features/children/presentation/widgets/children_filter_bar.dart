import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../providers/children_providers.dart';

/// Filter chips and search bar for Children Roster.
class ChildrenFilterBar extends ConsumerWidget {
  const ChildrenFilterBar({super.key, required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final facilitiesAsync = ref.watch(myFacilitiesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Search text field
        TextField(
          key: const Key('children_search_input'),
          controller: searchController,
          decoration: InputDecoration(
            hintText: 'Search children by name, NIK, or MRID...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      searchController.clear();
                      filterNotifier.setSearch(null);
                    },
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          onSubmitted: (val) {
            final query = val.trim();
            filterNotifier.setSearch(query.isEmpty ? null : query);
          },
        ),
        const SizedBox(height: 12),

        // Filter chips row wrapped in Wrap to prevent RenderFlex overflow
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // Sex filters
            Text(
              'Sex:',
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.visualTokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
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

            // Immunization Status filters
            Text(
              'Status:',
              style: theme.textTheme.labelMedium?.copyWith(
                color: context.visualTokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            FilterChip(
              key: const Key('filter_chip_status_all'),
              label: const Text('All'),
              selected: filter.immunizationStatus == null,
              onSelected: (_) => filterNotifier.setImmunizationStatus(null),
            ),
            FilterChip(
              key: const Key('filter_chip_status_up_to_date'),
              label: const Text('Up To Date'),
              selected:
                  filter.immunizationStatus == ChildOverallStatus.upToDate,
              onSelected: (_) => filterNotifier.setImmunizationStatus(
                ChildOverallStatus.upToDate,
              ),
            ),
            FilterChip(
              key: const Key('filter_chip_status_complete'),
              label: const Text('Complete for Age'),
              selected:
                  filter.immunizationStatus ==
                  ChildOverallStatus.completeForAge,
              onSelected: (_) => filterNotifier.setImmunizationStatus(
                ChildOverallStatus.completeForAge,
              ),
            ),
            FilterChip(
              key: const Key('filter_chip_status_overdue'),
              label: const Text('Overdue'),
              selected: filter.immunizationStatus == ChildOverallStatus.overdue,
              onSelected: (_) => filterNotifier.setImmunizationStatus(
                ChildOverallStatus.overdue,
              ),
            ),

            // Facility Dropdown
            facilitiesAsync.maybeWhen(
              data: (facilities) {
                if (facilities.isEmpty) return const SizedBox.shrink();
                return Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(width: 8),
                      Text('Facility:', style: theme.textTheme.labelMedium),
                      const SizedBox(width: 4),
                      Flexible(
                        child: DropdownButton<String?>(
                          key: const Key('children_filter_facility_dropdown'),
                          value: filter.facilityId,
                          isExpanded: true,
                          hint: const Text('All Facilities'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text(
                                'All Facilities',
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

            // Clear all filters if any active
            if (filter.search != null ||
                filter.sex != null ||
                filter.immunizationStatus != null ||
                filter.facilityId != null ||
                filter.wilayahId != null)
              ActionChip(
                key: const Key('children_filter_clear_all'),
                avatar: const Icon(Icons.clear, size: 16),
                label: const Text('Clear Filters'),
                onPressed: () {
                  searchController.clear();
                  filterNotifier.reset();
                },
              ),
          ],
        ),
      ],
    );
  }
}
