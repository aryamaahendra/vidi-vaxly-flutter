import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/overdue_providers.dart';
import '../../../../shared/widgets/home_overdue_card.dart';
import '../widgets/overdue_filter_bar.dart';
import '../widgets/overdue_pagination_controls.dart';
import '../widgets/overdue_roster_sections.dart';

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
        title: LocalizedText((l10n) => l10n.cannotRecordVisitNoFacilities),
        icon: const Icon(RemixIcons.error_warning_line),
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
              ? ExpandedOverdueLayout(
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
                      OverdueHeaderRow(totalCount: response?.total),
                      if (hasNoFacilities) ...[
                        const SizedBox(height: 16),
                        AppAlertBanner(
                          key: const Key('overdue_no_facilities_banner'),
                          tone: AppAlertTone.warning,
                          message: context.l10n.overdueNoFacilitiesMessage,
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
                        error: (error, _) => OverdueErrorState(
                          error: error,
                          typography: typography,
                          tokens: tokens,
                          onRetry: () => ref.invalidate(overdueListProvider),
                        ),
                        data: (data) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (data.items.isEmpty)
                              OverdueEmptyState(
                                hasActiveFilters: hasActiveFilters,
                                onClearFilters: _clearAllFilters,
                              )
                            else
                              Column(
                                key: const Key('overdue_compact_list'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final child in data.items)
                                    HomeOverdueCard(
                                      child: child,
                                      lastVisit: child.lastVisitDate,
                                      onDetail: () =>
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
