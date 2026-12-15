import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/paginated_children.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/children_providers.dart';
import '../../../../shared/widgets/child_card.dart';
import '../widgets/child_table_row.dart';
import '../widgets/children_filter_bar.dart';
import '../widgets/children_pagination_controls.dart';

/// Paginated roster screen for managing and filtering children (`/children`),
/// matching `ChildrenPage.tsx`.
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

  void _clearAllFilters() {
    _searchController.clear();
    ref.read(wilayahCascadeFamily(kChildrenWilayahScope).notifier).reset();
    ref.read(childrenFilterProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final rosterAsync = ref.watch(childrenRosterProvider);
    final paginated = rosterAsync.asData?.value;

    final hasActiveFilters =
        (filter.search != null && filter.search!.trim().isNotEmpty) ||
        filter.sex != null ||
        filter.immunizationStatus != null ||
        filter.facilityId != null ||
        filter.wilayahId != null;

    final bottomSafeInset = MediaQuery.paddingOf(context).bottom;
    final floatingBottom =
        (context.isCompact ? context.floatingDockBottomPadding : 16.0) +
        bottomSafeInset;
    final scrollBottomPadding = floatingBottom + 64.0;

    return FScaffold(
      childPad: false,
      child: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: ContentConstraint(
              maxWidth: 1200,
              child: context.isExpandedUp
                  ? _ExpandedRosterLayout(
                      searchController: _searchController,
                      paginated: paginated,
                      rosterAsync: rosterAsync,
                      filter: filter,
                      filterNotifier: filterNotifier,
                      hasActiveFilters: hasActiveFilters,
                      onClearFilters: _clearAllFilters,
                      onRetry: () => ref.invalidate(childrenRosterProvider),
                      bottomPadding: scrollBottomPadding,
                    )
                  : SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.only(
                        top: 16,
                        bottom: scrollBottomPadding,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ChildrenFilterBar(
                            searchController: _searchController,
                            shownCount: paginated?.items.length,
                            totalCount: paginated?.total,
                            onRegisterChild: () =>
                                context.push('/children/new'),
                          ),
                          const SizedBox(height: 16),
                          rosterAsync.when(
                            loading: () => const Padding(
                              key: Key('children_roster_loading'),
                              padding: EdgeInsets.symmetric(vertical: 48),
                              child: Center(child: FCircularProgress()),
                            ),
                            error: (error, _) => _ChildrenErrorState(
                              error: error,
                              typography: typography,
                              tokens: tokens,
                              onRetry: () =>
                                  ref.invalidate(childrenRosterProvider),
                            ),
                            data: (data) => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (data.items.isEmpty)
                                  _ChildrenEmptyState(
                                    hasActiveFilters: hasActiveFilters,
                                    onClearFilters: _clearAllFilters,
                                  )
                                else
                                  Column(
                                    key: const Key('children_compact_list'),
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final child in data.items)
                                        ChildCard(
                                          child: child,
                                          onTap: () => context.push(
                                            '/children/${child.id}',
                                          ),
                                        ),
                                    ],
                                  ),
                                const SizedBox(height: 4),
                                ChildrenPaginationControls(
                                  currentPage: filter.page,
                                  totalPages: data.totalPages,
                                  totalItems: data.total,
                                  pageSize: filter.pageSize,
                                  onPageSelected: filterNotifier.setPage,
                                  onPageSizeChanged: filterNotifier.setPageSize,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandedRosterLayout extends StatelessWidget {
  const _ExpandedRosterLayout({
    required this.searchController,
    required this.paginated,
    required this.rosterAsync,
    required this.filter,
    required this.filterNotifier,
    required this.hasActiveFilters,
    required this.onClearFilters,
    required this.onRetry,
    required this.bottomPadding,
  });

  final TextEditingController searchController;
  final PaginatedChildren? paginated;
  final AsyncValue<PaginatedChildren> rosterAsync;
  final ChildrenFilterState filter;
  final ChildrenFilterNotifier filterNotifier;
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onRetry;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ChildrenFilterBar(
            searchController: searchController,
            shownCount: paginated?.items.length,
            totalCount: paginated?.total,
            onRegisterChild: () => context.push('/children/new'),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: rosterAsync.when(
              loading: () => const Center(
                key: Key('children_roster_loading'),
                child: FCircularProgress(),
              ),
              error: (error, _) => Center(
                child: SingleChildScrollView(
                  child: _ChildrenErrorState(
                    error: error,
                    typography: typography,
                    tokens: tokens,
                    onRetry: onRetry,
                  ),
                ),
              ),
              data: (data) {
                if (data.items.isEmpty) {
                  return Center(
                    child: SingleChildScrollView(
                      child: _ChildrenEmptyState(
                        hasActiveFilters: hasActiveFilters,
                        onClearFilters: onClearFilters,
                      ),
                    ),
                  );
                }

                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.paperAlt,
                        borderRadius: BorderRadius.circular(tokens.innerRadius),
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
                              l10n.childrenColNameMrid,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              l10n.childrenColDobAge,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 70,
                            child: Text(
                              l10n.childrenColSex,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              l10n.childrenColWilayah,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              l10n.childrenColPrimaryGuardian,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              l10n.childrenColGrowthVisit,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 170,
                            child: Text(
                              l10n.childrenColStatus,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        key: const Key('children_expanded_table'),
                        itemCount: data.items.length,
                        itemBuilder: (context, index) {
                          final child = data.items[index];
                          return ChildTableRow(
                            child: child,
                            onTap: () => context.push('/children/${child.id}'),
                          );
                        },
                      ),
                    ),
                    ChildrenPaginationControls(
                      currentPage: filter.page,
                      totalPages: data.totalPages,
                      totalItems: data.total,
                      pageSize: filter.pageSize,
                      onPageSelected: filterNotifier.setPage,
                      onPageSizeChanged: filterNotifier.setPageSize,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ChildrenErrorState extends StatelessWidget {
  const _ChildrenErrorState({
    required this.error,
    required this.typography,
    required this.tokens,
    required this.onRetry,
  });

  final Object error;
  final FTypography typography;
  final AppVisualTokens tokens;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppSurfaceCard(
      key: const Key('children_roster_error'),
      padding: const EdgeInsets.all(24),
      color: tokens.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(FLucideIcons.circleAlert, size: 40, color: tokens.crimson),
          const SizedBox(height: 12),
          Text(
            l10n.childrenErrorTitle,
            textAlign: TextAlign.center,
            style: AppTheme.displayTextStyle(context, fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            localizeError(error, l10n),
            textAlign: TextAlign.center,
            style: typography.body.xs2.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 16),
          FButton(
            key: const Key('children_roster_retry_button'),
            prefix: const Icon(FLucideIcons.refreshCw, size: 16),
            onPress: onRetry,
            child: Text(l10n.commonRetry),
          ),
        ],
      ),
    );
  }
}

class _ChildrenEmptyState extends StatelessWidget {
  const _ChildrenEmptyState({
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return AppSurfaceCard(
      key: const Key('children_roster_empty'),
      padding: const EdgeInsets.all(24),
      color: tokens.surface,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.childrenEmptyTitle,
            textAlign: TextAlign.center,
            style: typography.body.sm.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.childrenEmptyMessage,
            textAlign: TextAlign.center,
            style: typography.body.xs2.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (hasActiveFilters)
                FButton(
                  key: const Key('empty_state_clear_filters_button'),
                  variant: .outline,
                  onPress: onClearFilters,
                  child: Text(l10n.commonClearFilters),
                ),
              FButton(
                key: const Key('empty_state_register_child_button'),
                onPress: () => context.push('/children/new'),
                child: Text(l10n.homeQuickActionRegisterChild),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
