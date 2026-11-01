import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../providers/overdue_providers.dart';
import '../widgets/overdue_card.dart';
import '../widgets/overdue_filter_bar.dart';
import '../widgets/overdue_pagination_controls.dart';
import '../widgets/overdue_table_row.dart';

/// Paginated overdue immunization outreach roster screen (`/overdue`).
class OverdueScreen extends ConsumerStatefulWidget {
  const OverdueScreen({super.key});

  @override
  ConsumerState<OverdueScreen> createState() => _OverdueScreenState();
}

class _OverdueScreenState extends ConsumerState<OverdueScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final currentSearch = ref.read(overdueFilterProvider).search ?? '';
    _searchController = TextEditingController(text: currentSearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onRecordVisit(BuildContext context, String childId) {
    final myFacilities = ref.read(myFacilitiesProvider).value ?? const [];
    if (myFacilities.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot record visit: You have no assigned health facilities.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    context.push('/children/$childId/visits/new');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filter = ref.watch(overdueFilterProvider);
    final filterNotifier = ref.read(overdueFilterProvider.notifier);
    final overdueAsync = ref.watch(overdueListProvider);

    final hasActiveFilters =
        (filter.search != null && filter.search!.trim().isNotEmpty) ||
        filter.overdueRange != null ||
        filter.vaccineName != null ||
        filter.facilityId != null ||
        filter.wilayahId != null ||
        filter.sex != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Overdue Outreach Roster'),
        actions: [
          // Total overdue count chip in app bar
          overdueAsync.maybeWhen(
            data: (response) => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  key: const Key('overdue_total_count_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${response.total} Overdue',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: SafeArea(
        child: ContentConstraint(
          maxWidth: 1200,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              // Search & Filter bar
              OverdueFilterBar(searchController: _searchController),
              const SizedBox(height: 16),

              // Roster Content Area
              Expanded(
                child: overdueAsync.when(
                  loading: () => const Center(
                    key: Key('overdue_roster_loading'),
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, _) => Center(
                    key: const Key('overdue_roster_error'),
                    child: SingleChildScrollView(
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
                            'Failed to load overdue roster',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            key: const Key('overdue_roster_retry_button'),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            onPressed: () =>
                                ref.invalidate(overdueListProvider),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (response) {
                    if (response.items.isEmpty) {
                      return _buildEmptyState(
                        theme,
                        hasActiveFilters,
                        filterNotifier,
                      );
                    }
                    return _buildRosterList(
                      context,
                      response,
                      filter.page,
                      filterNotifier,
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

  Widget _buildEmptyState(
    ThemeData theme,
    bool hasActiveFilters,
    OverdueFilterNotifier filterNotifier,
  ) {
    if (hasActiveFilters) {
      return Center(
        key: const Key('overdue_roster_empty_filtered'),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.search_off_rounded,
                size: 56,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'No matches for active filters',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Try adjusting or resetting your filter criteria.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                key: const Key('empty_state_clear_filters_button'),
                icon: const Icon(Icons.clear, size: 16),
                label: const Text('Clear Filters'),
                onPressed: () {
                  _searchController.clear();
                  ref
                      .read(wilayahCascadeFamily(kOverdueWilayahScope).notifier)
                      .reset();
                  filterNotifier.reset();
                },
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      key: const Key('overdue_roster_empty_in_scope'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline_rounded,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'No overdue children in scope',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'All children in your assigned facilities are currently up to date on scheduled immunizations.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRosterList(
    BuildContext context,
    OverdueListResponse response,
    int currentPage,
    OverdueFilterNotifier filterNotifier,
  ) {
    return Column(
      children: [
        Expanded(
          child: ResponsiveBuilder(
            compact: ListView.builder(
              key: const Key('overdue_compact_list'),
              itemCount: response.items.length,
              itemBuilder: (context, index) {
                final child = response.items[index];
                return OverdueCard(
                  child: child,
                  onTap: () => context.push('/children/${child.id}'),
                  onRecordVisit: () => _onRecordVisit(context, child.id),
                );
              },
            ),
            expanded: Column(
              children: [
                // Table header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Child Name / MRID',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Age / Sex',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Wilayah / Facility',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Overdue Doses',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Primary Guardian',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: Text(
                          'Overdue',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        child: Text(
                          'Action',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    key: const Key('overdue_expanded_table'),
                    itemCount: response.items.length,
                    itemBuilder: (context, index) {
                      final child = response.items[index];
                      return OverdueTableRow(
                        child: child,
                        onTap: () => context.push('/children/${child.id}'),
                        onRecordVisit: () => _onRecordVisit(context, child.id),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),

        // Pagination controls
        OverduePaginationControls(
          currentPage: response.page,
          totalPages: response.totalPages,
          totalItems: response.total,
          onPrevious: response.hasPreviousPage
              ? () => filterNotifier.setPage(currentPage - 1)
              : null,
          onNext: response.hasNextPage
              ? () => filterNotifier.setPage(currentPage + 1)
              : null,
        ),
      ],
    );
  }
}
