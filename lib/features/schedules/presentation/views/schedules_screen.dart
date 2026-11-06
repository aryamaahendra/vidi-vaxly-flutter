import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../data/models/posyandu_schedule.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/reference_providers.dart';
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
    final session = ref.watch(sessionProvider);
    final isStaff = switch (session) {
      SessionAuthenticated(:final user) => user.role == UserRole.staff,
      _ => true,
    };
    final defaultMySchedules = isStaff;

    final filter = ref.watch(schedulesFilterProvider);
    final filterNotifier = ref.read(schedulesFilterProvider.notifier);
    final schedulesAsync = ref.watch(schedulesListProvider);
    final facilitiesAsync = ref.watch(posyanduFacilitiesProvider);

    final hasActiveFilters =
        (filter.search != null && filter.search!.trim().isNotEmpty) ||
        filter.status != null ||
        filter.facilityId != null ||
        (filter.mySchedules != defaultMySchedules);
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
                      selected: filter.status == null,
                      label: const Text('All'),
                      onSelected: (selected) {
                        if (selected) filterNotifier.setStatus(null);
                      },
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_today_chip'),
                      selected: filter.status == PosyanduScheduleStatus.today,
                      label: const Text('Today'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleStatus.today,
                          );
                        }
                      },
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_upcoming_chip'),
                      selected:
                          filter.status == PosyanduScheduleStatus.upcoming,
                      label: const Text('Upcoming'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleStatus.upcoming,
                          );
                        }
                      },
                    ),
                    ChoiceChip(
                      key: const Key('filter_status_completed_chip'),
                      selected:
                          filter.status == PosyanduScheduleStatus.completed,
                      label: const Text('Completed'),
                      onSelected: (selected) {
                        if (selected) {
                          filterNotifier.setStatus(
                            PosyanduScheduleStatus.completed,
                          );
                        }
                      },
                    ),
                    // Posyandu Facility Dropdown
                    facilitiesAsync.when(
                      data: (facilities) {
                        if (facilities.isEmpty) return const SizedBox.shrink();
                        return Container(
                          constraints: const BoxConstraints(maxWidth: 240),
                          child: DropdownButton<String?>(
                            key: const Key(
                              'schedules_filter_facility_dropdown',
                            ),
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
                            onChanged: (val) =>
                                filterNotifier.setFacilityId(val),
                          ),
                        );
                      },
                      loading: () => const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      error: (error, stackTrace) => ActionChip(
                        avatar: const Icon(Icons.refresh, size: 16),
                        label: const Text('Retry facilities'),
                        onPressed: () =>
                            ref.invalidate(posyanduFacilitiesProvider),
                      ),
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
                            color: theme.colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            error is AppException
                                ? error.message
                                : 'Failed to load schedules. Please try again.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.error,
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
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No Posyandu Schedules found',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Try adjusting your search or filters.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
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
                                    return ScheduleCard(schedule: item);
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
                                          color: theme
                                              .colorScheme
                                              .surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Date & Time',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Facility / Wilayah',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            SizedBox(
                                              width: 100,
                                              child: Text(
                                                'Status',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 3,
                                              child: Text(
                                                'Assigned Staff',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                'Attendance',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 2,
                                              child: Text(
                                                'Doses',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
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
