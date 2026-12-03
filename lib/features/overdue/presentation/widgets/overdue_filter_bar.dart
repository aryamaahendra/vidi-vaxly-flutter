import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/app_surface_card.dart';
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
    final theme = context.theme;
    final tokens = context.visualTokens;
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
        FTextField(
          key: const Key('overdue_search_input'),
          control: FTextFieldControl.managed(
            controller: widget.searchController,
          ),
          hint: 'Search by child name or Medical Record ID...',
          prefixBuilder: (context, style, states) => const Padding(
            padding: EdgeInsetsDirectional.only(start: 12),
            child: Icon(FLucideIcons.search, size: 16),
          ),
          suffixBuilder: widget.searchController.text.isNotEmpty
              ? (context, style, states) => FButton.icon(
                  key: const Key('overdue_search_clear_button'),
                  variant: FButtonVariant.ghost,
                  onPress: () {
                    widget.searchController.clear();
                    filterNotifier.setSearch(null);
                  },
                  child: const Icon(FLucideIcons.x, size: 16),
                )
              : null,
          onSubmit: (val) {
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
            Text(
              'Overdue Range:',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            AppFilterChip(
              key: const Key('filter_chip_range_all'),
              label: 'All',
              selected: filter.overdueRange == null,
              onSelected: (_) => filterNotifier.setOverdueRange(null),
            ),
            AppFilterChip(
              key: const Key('filter_chip_range_under_1_month'),
              label: OverdueRange.under1Month.label,
              selected: filter.overdueRange == OverdueRange.under1Month,
              onSelected: (_) =>
                  filterNotifier.setOverdueRange(OverdueRange.under1Month),
            ),
            AppFilterChip(
              key: const Key('filter_chip_range_1_to_3_months'),
              label: OverdueRange.oneToThreeMonths.label,
              selected: filter.overdueRange == OverdueRange.oneToThreeMonths,
              onSelected: (_) =>
                  filterNotifier.setOverdueRange(OverdueRange.oneToThreeMonths),
            ),
            AppFilterChip(
              key: const Key('filter_chip_range_over_3_months'),
              label: OverdueRange.overThreeMonths.label,
              selected: filter.overdueRange == OverdueRange.overThreeMonths,
              onSelected: (_) =>
                  filterNotifier.setOverdueRange(OverdueRange.overThreeMonths),
            ),

            const SizedBox(width: 8),

            // Sex FilterChips
            Text(
              'Sex:',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            AppFilterChip(
              key: const Key('filter_chip_sex_all'),
              label: 'All',
              selected: filter.sex == null,
              onSelected: (_) => filterNotifier.setSex(null),
            ),
            AppFilterChip(
              key: const Key('filter_chip_sex_male'),
              label: 'Male',
              selected: filter.sex == ChildSex.male,
              onSelected: (_) => filterNotifier.setSex(ChildSex.male),
            ),
            AppFilterChip(
              key: const Key('filter_chip_sex_female'),
              label: 'Female',
              selected: filter.sex == ChildSex.female,
              onSelected: (_) => filterNotifier.setSex(ChildSex.female),
            ),

            const SizedBox(width: 8),

            // Vaccine Dropdown
            catalogsAsync.maybeWhen(
              data: (catalogs) {
                if (catalogs.vaccines.isEmpty) return const SizedBox.shrink();
                return Container(
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Vaccine:',
                        style: theme.typography.body.xs.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: FSelect<String>(
                          key: const Key('overdue_filter_vaccine_dropdown'),
                          hint: 'All Vaccines',
                          control: FSelectControl.lifted(
                            value: filter.vaccineName,
                            onChange: (val) => filterNotifier.setVaccineName(
                              val == '' ? null : val,
                            ),
                          ),
                          items: {
                            'All Vaccines': '',
                            for (final v in catalogs.vaccines) v.name: v.name,
                          },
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
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Facility:',
                        style: theme.typography.body.xs.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: FSelect<String>(
                          key: const Key('overdue_filter_facility_dropdown'),
                          hint: 'All Assigned',
                          control: FSelectControl.lifted(
                            value: filter.facilityId,
                            onChange: (val) => filterNotifier.setFacilityId(
                              val == '' ? null : val,
                            ),
                          ),
                          items: {
                            'All Assigned': '',
                            for (final f in facilities) f.name: f.id,
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),

            const SizedBox(width: 8),

            // Wilayah Toggle Button
            FButton(
              key: const Key('overdue_filter_wilayah_toggle_button'),
              variant: FButtonVariant.outline,
              size: FButtonSizeVariant.sm,
              prefix: Icon(
                _isWilayahExpanded
                    ? FLucideIcons.chevronUp
                    : FLucideIcons.mapPin,
                size: 16,
              ),
              onPress: () {
                setState(() {
                  _isWilayahExpanded = !_isWilayahExpanded;
                });
              },
              child: Text(
                filter.wilayahId != null
                    ? 'Wilayah: Selected'
                    : 'Filter Wilayah',
              ),
            ),

            // Clear all filters if any active
            if (hasActiveFilters)
              FButton(
                key: const Key('overdue_filter_clear_all'),
                variant: FButtonVariant.outline,
                size: FButtonSizeVariant.sm,
                prefix: const Icon(FLucideIcons.x, size: 16),
                onPress: () {
                  widget.searchController.clear();
                  ref
                      .read(wilayahCascadeFamily(widget.wilayahScope).notifier)
                      .reset();
                  filterNotifier.reset();
                },
                child: const Text('Clear Filters'),
              ),
          ],
        ),

        // Expandable Wilayah selection panel
        if (_isWilayahExpanded) ...[
          const SizedBox(height: 12),
          AppSurfaceCard(
            color: tokens.paperAlt,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Filter by Wilayah (Administrative Area)',
                      style: AppTheme.displayTextStyle(context, fontSize: 14),
                    ),
                    FTooltip(
                      tipBuilder: (context, _) =>
                          const Text('Close Wilayah Filter'),
                      child: FButton.icon(
                        variant: FButtonVariant.ghost,
                        onPress: () {
                          setState(() {
                            _isWilayahExpanded = false;
                          });
                        },
                        child: const Icon(FLucideIcons.x, size: 18),
                      ),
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
                    child: FButton(
                      key: const Key('overdue_clear_wilayah_button'),
                      variant: FButtonVariant.ghost,
                      size: FButtonSizeVariant.sm,
                      prefix: const Icon(FLucideIcons.x, size: 14),
                      onPress: () {
                        ref
                            .read(
                              wilayahCascadeFamily(widget.wilayahScope)
                                  .notifier,
                            )
                            .reset();
                        _onWilayahChanged(null);
                      },
                      child: const Text('Clear Wilayah Filter'),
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
