import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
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
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final rosterAsync = ref.watch(childrenRosterProvider);
    final totalCount = rosterAsync.asData?.value.total;

    return FScaffold(
      header: FHeader(
        title: const Text('Children'),
        suffixes: [
          if (context.isCompact)
            FTooltip(
              tipBuilder: (context, _) => const Text('Register Child'),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: FButton.icon(
                  key: const Key('register_child_button'),
                  onPress: () => context.push('/children/new'),
                  child: const Icon(FLucideIcons.userPlus),
                ),
              ),
            )
          else
            FButton(
              key: const Key('register_child_button'),
              prefix: const Icon(FLucideIcons.userPlus),
              onPress: () => context.push('/children/new'),
              child: const Text('Register Child'),
            ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ContentConstraint(
          maxWidth: 1200,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),

              // Search & Filter controls (Bottom-Sheet Studio)
              ChildrenFilterBar(
                searchController: _searchController,
                totalCount: totalCount,
              ),
              const SizedBox(height: 14),

              // Roster Content Area
              Expanded(
                child: rosterAsync.when(
                  loading: () => const Center(
                    key: Key('children_roster_loading'),
                    child: FCircularProgress(),
                  ),
                  error: (error, _) => Center(
                    key: const Key('children_roster_error'),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            FLucideIcons.circleAlert,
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
                            style: typography.body.xs2.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FButton(
                            key: const Key('children_roster_retry_button'),
                            prefix: const Icon(FLucideIcons.refreshCw),
                            onPress: () =>
                                ref.invalidate(childrenRosterProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (paginated) {
                    if (paginated.items.isEmpty) {
                      return _ChildrenEmptyState(
                        onClearFilters: () {
                          _searchController.clear();
                          filterNotifier.reset();
                        },
                      );
                    }
                    return _ChildrenRosterList(
                      paginated: paginated,
                      currentPage: filter.page,
                      pageSize: filter.pageSize,
                      filterNotifier: filterNotifier,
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

class _ChildrenEmptyState extends StatelessWidget {
  const _ChildrenEmptyState({required this.onClearFilters});

  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    return Center(
      key: const Key('children_roster_empty'),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FLucideIcons.users, size: 56, color: tokens.inkMuted),
            const SizedBox(height: 16),
            Text(
              'No children found matching criteria',
              style: AppTheme.displayTextStyle(context, fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              'Try clearing some filters or register a new child.',
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FButton(
                  key: const Key('empty_state_clear_filters_button'),
                  variant: .outline,
                  onPress: onClearFilters,
                  child: const Text('Clear Filters'),
                ),
                FButton(
                  key: const Key('empty_state_register_child_button'),
                  onPress: () => context.push('/children/new'),
                  child: const Text('Register Child'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChildrenRosterList extends StatelessWidget {
  const _ChildrenRosterList({
    required this.paginated,
    required this.currentPage,
    required this.pageSize,
    required this.filterNotifier,
  });

  final PaginatedChildren paginated;
  final int currentPage;
  final int pageSize;
  final ChildrenFilterNotifier filterNotifier;

  @override
  Widget build(BuildContext context) {
    final rosterContent = ResponsiveBuilder(
      compact: ListView.builder(
        key: const Key('children_compact_list'),
        padding: EdgeInsets.only(bottom: context.floatingDockBottomPadding),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.visualTokens.paperAlt,
              borderRadius: BorderRadius.circular(6),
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
    );

    return Column(
      children: [
        Expanded(child: rosterContent),
        ChildrenPaginationControls(
          currentPage: currentPage,
          totalPages: paginated.totalPages,
          totalItems: paginated.total,
          pageSize: pageSize,
          onPageSelected: filterNotifier.setPage,
          onPageSizeChanged: filterNotifier.setPageSize,
        ),
      ],
    );
  }
}
