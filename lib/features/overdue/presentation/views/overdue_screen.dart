import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/overdue_providers.dart';
import '../widgets/overdue_card.dart';
import '../widgets/overdue_filter_bar.dart';
import '../widgets/overdue_pagination_controls.dart';
import '../widgets/overdue_table_row.dart';

/// Paginated overdue immunization outreach roster screen (`/overdue`),
/// matching `OverduePage.tsx`.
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

  void _clearAllFilters() {
    _searchController.clear();
    ref.read(wilayahCascadeFamily(kOverdueWilayahScope).notifier).reset();
    ref.read(overdueFilterProvider.notifier).reset();
  }

  void _onRecordVisit(BuildContext context, String childId) {
    final myFacilities = ref.read(myFacilitiesProvider).value ?? const [];
    if (myFacilities.isEmpty) {
      showFToast(
        context: context,
        title: const Text(
          'Cannot record visit: staff account has 0 assigned facilities.',
        ),
        icon: const Icon(FLucideIcons.alertCircle),
        variant: FToastVariant.destructive,
      );
      return;
    }
    context.push('/children/$childId/visits/new');
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(overdueFilterProvider);
    final filterNotifier = ref.read(overdueFilterProvider.notifier);
    final overdueAsync = ref.watch(overdueListProvider);
    final facilitiesAsync = ref.watch(myFacilitiesProvider);
    final response = overdueAsync.asData?.value;

    final hasNoFacilities = facilitiesAsync.asData?.value.isEmpty == true;
    final hasActiveFilters =
        (filter.search != null && filter.search!.trim().isNotEmpty) ||
        filter.overdueRange != null ||
        filter.vaccineName != null ||
        filter.facilityId != null ||
        filter.wilayahId != null ||
        filter.sex != null ||
        filter.asOf != null;

    final bottomSafeInset = MediaQuery.paddingOf(context).bottom;
    final scrollBottomPadding =
        (context.isCompact ? context.floatingDockBottomPadding : 16.0) +
        bottomSafeInset +
        32.0;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        bottom: false,
        child: ContentConstraint(
          maxWidth: 1200,
          child: context.isExpandedUp
              ? _ExpandedOverdueLayout(
                  searchController: _searchController,
                  overdueAsync: overdueAsync,
                  response: response,
                  filter: filter,
                  filterNotifier: filterNotifier,
                  hasNoFacilities: hasNoFacilities,
                  hasActiveFilters: hasActiveFilters,
                  onClearFilters: _clearAllFilters,
                  onRecordVisit: (id) => _onRecordVisit(context, id),
                  onRetry: () => ref.invalidate(overdueListProvider),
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
                      _OverdueHeaderRow(totalCount: response?.total),
                      if (hasNoFacilities) ...[
                        const SizedBox(height: 16),
                        const AppAlertBanner(
                          key: Key('overdue_no_facilities_banner'),
                          tone: AppAlertTone.warning,
                          message: 'Your staff account has 0 assigned facilities. Visit recording is currently restricted.',
                        ),
                      ],
                      const SizedBox(height: 16),
                      OverdueFilterBar(searchController: _searchController),
                      const SizedBox(height: 16),
                      overdueAsync.when(
                        loading: () => const Padding(
                          key: Key('overdue_roster_loading'),
                          padding: EdgeInsets.symmetric(vertical: 48),
                          child: Center(child: FCircularProgress()),
                        ),
                        error: (error, _) => _OverdueErrorState(
                          error: error,
                          typography: typography,
                          tokens: tokens,
                          onRetry: () => ref.invalidate(overdueListProvider),
                        ),
                        data: (data) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (data.items.isEmpty)
                              _OverdueEmptyState(
                                hasActiveFilters: hasActiveFilters,
                                onClearFilters: _clearAllFilters,
                              )
                            else
                              Column(
                                key: const Key('overdue_compact_list'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final child in data.items)
                                    OverdueCard(
                                      child: child,
                                      onTap: () =>
                                          context.push('/children/${child.id}'),
                                      onRecordVisit: () =>
                                          _onRecordVisit(context, child.id),
                                    ),
                                ],
                              ),
                            const SizedBox(height: 4),
                            OverduePaginationControls(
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
    );
  }
}

class _OverdueHeaderRow extends StatelessWidget {
  const _OverdueHeaderRow({this.totalCount});

  final int? totalCount;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            'Overdue Outreach',
            style: AppTheme.displayTextStyle(
              context,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (totalCount != null) ...[
          const SizedBox(width: 12),
          Text(
            '$totalCount Overdue',
            key: const Key('overdue_total_count_label'),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.crimson,
            ),
          ),
        ],
      ],
    );
  }
}

class _ExpandedOverdueLayout extends StatelessWidget {
  const _ExpandedOverdueLayout({
    required this.searchController,
    required this.overdueAsync,
    required this.response,
    required this.filter,
    required this.filterNotifier,
    required this.hasNoFacilities,
    required this.hasActiveFilters,
    required this.onClearFilters,
    required this.onRecordVisit,
    required this.onRetry,
    required this.bottomPadding,
  });

  final TextEditingController searchController;
  final AsyncValue<OverdueListResponse> overdueAsync;
  final OverdueListResponse? response;
  final OverdueFilterState filter;
  final OverdueFilterNotifier filterNotifier;
  final bool hasNoFacilities;
  final bool hasActiveFilters;
  final VoidCallback onClearFilters;
  final ValueChanged<String> onRecordVisit;
  final VoidCallback onRetry;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.only(top: 16, bottom: bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OverdueHeaderRow(totalCount: response?.total),
          if (hasNoFacilities) ...[
            const SizedBox(height: 16),
            const AppAlertBanner(
              key: Key('overdue_no_facilities_banner'),
              tone: AppAlertTone.warning,
              message: 'Your staff account has 0 assigned facilities. Visit recording is currently restricted.',
            ),
          ],
          const SizedBox(height: 16),
          OverdueFilterBar(searchController: searchController),
          const SizedBox(height: 16),
          overdueAsync.when(
            loading: () => const Padding(
              key: Key('overdue_roster_loading'),
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: FCircularProgress()),
            ),
            error: (error, _) => _OverdueErrorState(
              error: error,
              typography: typography,
              tokens: tokens,
              onRetry: onRetry,
            ),
            data: (data) {
              if (data.items.isEmpty) {
                return _OverdueEmptyState(
                  hasActiveFilters: hasActiveFilters,
                  onClearFilters: onClearFilters,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          width: 190,
                          child: Text(
                            'Action',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ListView.builder(
                    key: const Key('overdue_expanded_table'),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: data.items.length,
                    itemBuilder: (context, index) {
                      final child = data.items[index];
                      return OverdueTableRow(
                        child: child,
                        onTap: () => context.push('/children/${child.id}'),
                        onRecordVisit: () => onRecordVisit(child.id),
                      );
                    },
                  ),
                  OverduePaginationControls(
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
        ],
      ),
    );
  }
}

class _OverdueEmptyState extends StatelessWidget {
  const _OverdueEmptyState({
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    if (hasActiveFilters) {
      return AppSurfaceCard(
        key: const Key('overdue_roster_empty_filtered'),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No matches for active filters',
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Clear or broaden your outreach filters to view overdue children.',
              textAlign: TextAlign.center,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: 14),
            FTappable(
              key: const Key('empty_state_clear_filters_button'),
              onPress: onClearFilters,
              child: Container(
                constraints: const BoxConstraints(minHeight: 42),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tokens.primary,
                  borderRadius: BorderRadius.circular(tokens.buttonRadius),
                  border: Border.all(
                    color: tokens.borderStrong,
                    width: tokens.borderWidth,
                  ),
                ),
                child: Text(
                  'Clear Filters',
                  style: typography.body.xs.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return AppSurfaceCard(
      key: const Key('overdue_roster_empty_in_scope'),
      color: tokens.primarySoft,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(FLucideIcons.checkCircle2, size: 28, color: tokens.tealDeep),
          const SizedBox(height: 8),
          Text(
            'No overdue children in scope',
            textAlign: TextAlign.center,
            style: AppTheme.displayTextStyle(context, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'All children in your scope are up to date.',
            textAlign: TextAlign.center,
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

class _OverdueErrorState extends StatelessWidget {
  const _OverdueErrorState({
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
    return Center(
      key: const Key('overdue_roster_error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FLucideIcons.alertCircle, size: 48, color: tokens.crimson),
            const SizedBox(height: 12),
            Text(
              'Failed to load overdue roster',
              style: AppTheme.displayTextStyle(context, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: 16),
            FButton(
              key: const Key('overdue_roster_retry_button'),
              prefix: const Icon(FLucideIcons.refreshCw),
              onPress: onRetry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
