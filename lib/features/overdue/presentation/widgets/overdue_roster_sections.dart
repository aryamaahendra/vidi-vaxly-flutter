import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/overdue_providers.dart';
import 'overdue_filter_bar.dart';
import 'overdue_pagination_controls.dart';
import 'overdue_table_row.dart';

class OverdueHeaderRow extends StatelessWidget {
  const OverdueHeaderRow({super.key, this.totalCount});

  final int? totalCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            l10n.overdueTitle,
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
            l10n.overdueTotalCount(totalCount!),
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

class ExpandedOverdueLayout extends StatelessWidget {
  const ExpandedOverdueLayout({
    super.key,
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
          OverdueFilterBar(searchController: searchController),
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
              onRetry: onRetry,
            ),
            data: (data) {
              if (data.items.isEmpty) {
                return OverdueEmptyState(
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
                    child: Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            context.l10n.overdueColChildNameMrid,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            context.l10n.overdueColAgeSex,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            context.l10n.overdueColWilayahFacility,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            context.l10n.overdueColOverdueDoses,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            context.l10n.overdueColPrimaryGuardian,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: Text(
                            context.l10n.navOverdue,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        SizedBox(
                          width: 190,
                          child: Text(
                            context.l10n.overdueColAction,
                            style: const TextStyle(fontWeight: FontWeight.bold),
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

class OverdueEmptyState extends StatelessWidget {
  const OverdueEmptyState({
    super.key,
    required this.hasActiveFilters,
    required this.onClearFilters,
  });

  final bool hasActiveFilters;
  final VoidCallback onClearFilters;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
              l10n.overdueEmptyFilteredTitle,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(
                fontWeight: FontWeight.w700,
                color: tokens.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.overdueEmptyFilteredMessage,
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
                  l10n.commonClearFilters,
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
          Icon(
            RemixIcons.checkbox_circle_line,
            size: 28,
            color: tokens.tealDeep,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.overdueEmptyInScopeTitle,
            textAlign: TextAlign.center,
            style: AppTheme.displayTextStyle(context, fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.overdueEmptyInScopeMessage,
            textAlign: TextAlign.center,
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

class OverdueErrorState extends StatelessWidget {
  const OverdueErrorState({
    super.key,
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
    return Center(
      key: const Key('overdue_roster_error'),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              RemixIcons.error_warning_line,
              size: 48,
              color: tokens.crimson,
            ),
            const SizedBox(height: 12),
            Text(
              l10n.overdueErrorTitle,
              style: AppTheme.displayTextStyle(context, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              localizeError(error, l10n),
              textAlign: TextAlign.center,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
            const SizedBox(height: 16),
            FButton(
              key: const Key('overdue_roster_retry_button'),
              prefix: const Icon(RemixIcons.refresh_line),
              onPress: onRetry,
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}
