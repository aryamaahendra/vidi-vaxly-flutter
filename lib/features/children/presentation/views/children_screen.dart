import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/breakpoints.dart';

import '../../../../shared/models/paginated_children.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../providers/children_providers.dart';
import '../widgets/child_card.dart';
import '../widgets/child_table_row.dart';
import '../widgets/children_filter_bar.dart';
import '../widgets/children_pagination_controls.dart';

/// Paginated roster screen for managing and filtering children (`/children`).
class ChildrenScreen extends ConsumerStatefulWidget {
  const ChildrenScreen({super.key});

  @override
  ConsumerState<ChildrenScreen> createState() => _ChildrenScreenState();
}

class _ChildrenScreenState extends ConsumerState<ChildrenScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final currentSearch = ref.read(childrenFilterProvider).search ?? '';
    _searchController = TextEditingController(text: currentSearch);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final rosterAsync = ref.watch(childrenRosterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Children Roster'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: context.isCompact
                ? IconButton.filled(
                    key: const Key('register_child_button'),
                    icon: const Icon(Icons.person_add_outlined),
                    tooltip: 'Register Child',
                    onPressed: () => context.push('/children/new'),
                  )
                : FilledButton.icon(
                    key: const Key('register_child_button'),
                    icon: const Icon(Icons.person_add_outlined),
                    label: const Text('Register Child'),
                    onPressed: () => context.push('/children/new'),
                  ),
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
              // Search & Filter controls
              ChildrenFilterBar(searchController: _searchController),
              const SizedBox(height: 16),

              // Roster Content Area
              Expanded(
                child: rosterAsync.when(
                  loading: () => const Center(
                    key: Key('children_roster_loading'),
                    child: CircularProgressIndicator(),
                  ),
                  error: (error, _) => Center(
                    key: const Key('children_roster_error'),
                    child: SingleChildScrollView(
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
                            'Failed to load children roster',
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            key: const Key('children_roster_retry_button'),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry'),
                            onPressed: () =>
                                ref.invalidate(childrenRosterProvider),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (paginated) {
                    if (paginated.items.isEmpty) {
                      return _buildEmptyState(theme, filterNotifier);
                    }
                    return _buildRosterList(
                      context,
                      paginated,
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
    ChildrenFilterNotifier filterNotifier,
  ) {
    final tokens = context.visualTokens;
    return Center(
      key: const Key('children_roster_empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people_outline_rounded,
              size: 56,
              color: tokens.inkMuted,
            ),
            const SizedBox(height: 16),
            Text(
              'No children found matching criteria',
              style: AppTheme.displayTextStyle(context, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Try clearing some filters or register a new child.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.inkMuted,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  key: const Key('empty_state_clear_filters_button'),
                  onPressed: () {
                    _searchController.clear();
                    filterNotifier.reset();
                  },
                  child: const Text('Clear Filters'),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  key: const Key('empty_state_register_child_button'),
                  onPressed: () => context.push('/children/new'),
                  child: const Text('Register Child'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRosterList(
    BuildContext context,
    PaginatedChildren paginated,
    int currentPage,
    ChildrenFilterNotifier filterNotifier,
  ) {
    return Column(
      children: [
        Expanded(
          child: ResponsiveBuilder(
            compact: ListView.builder(
              key: const Key('children_compact_list'),
              itemCount: paginated.items.length,
              itemBuilder: (context, index) {
                final child = paginated.items[index];
                return ChildCard(
                  child: child,
                  onTap: () => context.push('/children/${child.id}'),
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
                    color: context.visualTokens.paperAlt,
                    borderRadius: BorderRadius.circular(
                      context.visualTokens.isSoft ? 12 : 6,
                    ),
                    border: Border.all(
                      color: context.visualTokens.borderColor,
                      width: context.visualTokens.borderWidth,
                    ),
                  ),
                  child: Row(
                    children: const [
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
                          'DOB / Age',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(
                        width: 70,
                        child: Text(
                          'Sex',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Wilayah',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Primary Guardian',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Growth / Visit',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      SizedBox(
                        width: 155,
                        child: Text(
                          'Status',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    key: const Key('children_expanded_table'),
                    itemCount: paginated.items.length,
                    itemBuilder: (context, index) {
                      final child = paginated.items[index];
                      return ChildTableRow(
                        child: child,
                        onTap: () => context.push('/children/${child.id}'),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        // Pagination Controls
        ChildrenPaginationControls(
          currentPage: currentPage,
          totalPages: paginated.totalPages,
          totalItems: paginated.total,
          onPrevious: currentPage > 1
              ? () => filterNotifier.setPage(currentPage - 1)
              : null,
          onNext: currentPage < paginated.totalPages
              ? () => filterNotifier.setPage(currentPage + 1)
              : null,
        ),
      ],
    );
  }
}
