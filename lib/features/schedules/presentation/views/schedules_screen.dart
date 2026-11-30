import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../widgets/posyandu_facility_dropdown.dart';
import '../providers/schedules_providers.dart';
import '../widgets/schedule_card.dart';
import '../widgets/schedule_table_row.dart';
import '../widgets/schedules_pagination_controls.dart';

/// Paginated Posyandu Schedules list screen (`/schedules`).
class SchedulesScreen extends ConsumerStatefulWidget {
  const SchedulesScreen({super.key});

  @override
  ConsumerState<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends ConsumerState<SchedulesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final currentSearch = ref.read(schedulesFilterProvider).search ?? '';
    _searchController = TextEditingController(text: currentSearch);
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final filter = ref.watch(schedulesFilterProvider);
    final filterNotifier = ref.read(schedulesFilterProvider.notifier);
    final schedulesAsync = ref.watch(schedulesListProvider);
    final facilitiesAsync = ref.watch(posyanduFacilitiesProvider);
    final hasActiveFilters = filter.hasActiveFilters;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('schedules_back_button'),
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/home');
              }
            },
          ),
          title: const Text('Posyandu Schedules'),
          actions: [
            IconButton(
              key: const Key('schedules_refresh_button'),
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh',
              onPressed: () => ref.invalidate(schedulesListProvider),
            ),
          ],
        ),
        body: ContentConstraint(
          maxWidth: 1200,
          child: Column(
            children: [
              // Filter / Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  key: const Key('schedules_search_input'),
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search facility, wilayah, or staff...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            key: const Key('schedules_search_clear_button'),
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              filterNotifier.setSearch(null);
                            },
                          )
                        : null,
                    isDense: true,
                  ),
                  onSubmitted: (value) => filterNotifier.setSearch(value),
                ),
              ),
              // Filter chips, Facility dropdown, and Clear filters
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilterChip(
                      key: const Key('filter_my_schedules_chip'),
                      selected: filter.mySchedules ?? false,
                      label: const Text('My Schedules'),
                      onSelected: (selected) =>
                          filterNotifier.setMySchedules(selected),
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_all_chip'),
                      selected:
                          filter.status == PosyanduScheduleQueryStatus.all,
                      label: const Text('All'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleQueryStatus.all,
                          );
                        }
                      },
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_today_chip'),
                      selected:
                          filter.status == PosyanduScheduleQueryStatus.today,
                      label: const Text('Today'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleQueryStatus.today,
                          );
                        }
                      },
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_upcoming_chip'),
                      selected:
                          filter.status == PosyanduScheduleQueryStatus.upcoming,
                      label: const Text('Upcoming'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleQueryStatus.upcoming,
                          );
                        }
                      },
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_completed_chip'),
                      selected:
                          filter.status ==
                          PosyanduScheduleQueryStatus.completed,
                      label: const Text('Completed'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleQueryStatus.completed,
                          );
                        }
                      },
                    ),
                    // Posyandu Facility Dropdown
                    PosyanduFacilityDropdown(
                      facilitiesAsync: facilitiesAsync,
                      selectedFacilityId: filter.facilityId,
                      onChanged: (val) => filterNotifier.setFacilityId(val),
                      onRetry: () => ref.invalidate(posyanduFacilitiesProvider),
                    ),
                    // Clear all filters if any active
                    if (hasActiveFilters)
                      ActionChip(
                        key: const Key('schedules_filter_clear_all'),
                        avatar: const Icon(Icons.clear, size: 16),
                        label: const Text('Clear Filters'),
                        onPressed: () {
                          _searchController.clear();
                          filterNotifier.reset();
                        },
                      ),
                  ],
                ),
              ),
              const Divider(height: 16),
              // Body Content (Loading / Error / Empty / Data)
              Expanded(
                child: schedulesAsync.when(
                  loading: () => const Center(
                    key: Key('schedules_loading_indicator'),
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, _) => Center(
                    key: const Key('schedules_error_state'),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 48,
                            color: tokens.crimson,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            error is AppException
                                ? error.message
                                : 'Failed to load schedules. Please try again.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.crimson,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            key: const Key('schedules_retry_button'),
                            onPressed: () =>
                                ref.invalidate(schedulesListProvider),
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (response) {
                    if (response.items.isEmpty) {
                      return Center(
                        key: const Key('schedules_empty_state'),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 48,
                                color: tokens.inkMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Posyandu Schedules found',
                                style: AppTheme.displayTextStyle(
                                  context,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Try adjusting your search or filters.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final isExpanded = context.isExpandedUp;

                    return Column(
                      children: [
                        Expanded(
                          child: !isExpanded
                              ? ListView.builder(
                                  key: const Key('schedules_compact_list'),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  itemCount: response.items.length,
                                  itemBuilder: (context, index) {
                                    final item = response.items[index];
                                    return ScheduleCard(
                                      schedule: item,
                                      onTap: () =>
                                          context.push('/schedules/${item.id}'),
                                    );
                                  },
                                )
                              : Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Column(
                                    children: [
                                      // Table Header
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.paperAlt,
                                          borderRadius: BorderRadius.circular(
                                            tokens.isSoft ? 12 : 6,
                                          ),
                                          border: Border.all(
                                            color: tokens.borderColor,
                                            width: tokens.borderWidth,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Date & Time',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Facility / Wilayah',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 100,
                                              child: Text(
                                                'Status',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Assigned Staff',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                'Attendance',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                'Doses',
                                                style: theme
                                                    .textTheme
                                                    .titleSmall
                                                    ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Table List
                                      Expanded(
                                        child: ListView.builder(
                                          key: const Key(
                                            'schedules_table_list',
                                          ),
                                          itemCount: response.items.length,
                                          itemBuilder: (context, index) {
                                            final item = response.items[index];
                                            return ScheduleTableRow(
                                              schedule: item,
                                              onTap: () => context.push(
                                                '/schedules/${item.id}',
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: SchedulesPaginationControls(
                            currentPage: response.page,
                            totalPages: response.totalPages,
                            totalItems: response.total,
                            onPrevious: response.hasPreviousPage
                                ? () =>
                                      filterNotifier.setPage(response.page - 1)
                                : null,
                            onNext: response.hasNextPage
                                ? () =>
                                      filterNotifier.setPage(response.page + 1)
                                : null,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
