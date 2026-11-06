import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../data/models/dashboard_summary.dart';
import 'providers/dashboard_providers.dart';
import 'widgets/dashboard_kpi_card.dart';
import 'widgets/dashboard_quick_actions.dart';
import 'widgets/no_facilities_warning_banner.dart';
import 'widgets/recent_children_preview_card.dart';
import 'widgets/top_overdue_preview_card.dart';
import 'widgets/upcoming_schedules_preview_card.dart';

/// Field Dashboard screen for Vidi-Vaxly healthcare staff.
///
/// Features:
/// - Pull-to-refresh & AppBar refresh action
/// - Immediate Retry UI on request failure
/// - KPI Summary Cards (`Total Children`, `Overdue Children` with semantic tone when > 0, `Assigned Facilities`)
/// - 0-Facility banner for Staff users
/// - Prominent quick actions (`Scan KMS Card`, `Register Child`)
/// - Side-by-side or stacked Top Overdue and Recent Children preview cards
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final session = ref.watch(sessionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Home Dashboard'),
        centerTitle: false,
        actions: [
          IconButton(
            key: const Key('dashboard_refresh_button'),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Dashboard',
            onPressed: () {
              ref.read(dashboardProvider.notifier).refresh();
              ref.read(dashboardUpcomingSchedulesProvider.notifier).refresh();
            },
          ),
        ],
      ),
      body: SafeArea(
        child: dashboardAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _DashboardErrorView(
            error: error,
            onRetry: () => ref.read(dashboardProvider.notifier).refresh(),
          ),
          data: (summary) => RefreshIndicator(
            onRefresh: () async {
              await Future.wait([
                ref.read(dashboardProvider.notifier).refresh(),
                ref.read(dashboardUpcomingSchedulesProvider.notifier).refresh(),
              ]);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: ContentConstraint(
                maxWidth: 1200,
                child: _DashboardContent(summary: summary, session: session),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Content layout when dashboard summary has loaded.
class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.summary, required this.session});

  final DashboardSummary summary;
  final SessionState session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clinicalColors = context.clinicalColors;

    // Check if authenticated user is Staff with 0 facilities
    final isStaffWithoutFacilities = switch (session) {
      SessionAuthenticated(:final user) =>
        user.role == UserRole.staff && summary.assignedFacilityCount == 0,
      _ => false,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 0-facility warning callout
        if (isStaffWithoutFacilities) ...[
          const NoFacilitiesWarningBanner(),
          const SizedBox(height: 20),
        ],

        // KPI Summary Cards
        _buildKpiGrid(context, theme, clinicalColors),
        const SizedBox(height: 24),

        // Prominent Quick-Action Controls
        const DashboardQuickActions(),
        const SizedBox(height: 28),

        // Fault-isolated Upcoming Posyandu Schedules Preview
        const _UpcomingSchedulesSection(),
        const SizedBox(height: 28),

        // Responsive Previews: Side-by-side on expanded+ (>=840px), stacked on compact/medium
        ResponsiveBuilder(
          compact: _buildStackedPreviews(),
          medium: _buildStackedPreviews(),
          expanded: _buildSideBySidePreviews(),
        ),
      ],
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    ThemeData theme,
    ClinicalStatusColors clinicalColors,
  ) {
    final windowSize = context.windowSize;
    final overdueTone = summary.overdueCount > 0;

    final cards = [
      DashboardKpiCard(
        key: const Key('kpi_total_children'),
        title: 'Total Children',
        value: summary.totalChildren.toString(),
        icon: Icons.people_alt_rounded,
        iconColor: theme.colorScheme.primary,
      ),
      DashboardKpiCard(
        key: const Key('kpi_overdue_children'),
        title: 'Overdue Children',
        value: summary.overdueCount.toString(),
        icon: Icons.assignment_late_rounded,
        iconColor: overdueTone
            ? clinicalColors.overdue
            : theme.colorScheme.primary,
        valueColor: overdueTone ? clinicalColors.overdue : null,
        backgroundColor: overdueTone
            ? clinicalColors.overdueContainer.withValues(alpha: 0.25)
            : null,
        borderColor: overdueTone
            ? clinicalColors.overdue.withValues(alpha: 0.4)
            : null,
      ),
      DashboardKpiCard(
        key: const Key('kpi_assigned_facilities'),
        title: 'Assigned Facilities',
        value: summary.assignedFacilityCount.toString(),
        icon: Icons.local_hospital_rounded,
        iconColor: summary.assignedFacilityCount == 0
            ? theme.colorScheme.error
            : theme.colorScheme.secondary,
      ),
    ];

    // Responsive arrangement for the 3 KPI cards:
    // On compact: column of 3 cards
    // On medium: 2 on row 1, 1 spanning on row 2 (or wrap)
    // On expanded+: row of 3 cards
    if (windowSize == WindowSize.compact) {
      return Column(
        children: [
          cards[0],
          const SizedBox(height: 12),
          cards[1],
          const SizedBox(height: 12),
          cards[2],
        ],
      );
    }

    if (windowSize == WindowSize.medium) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 16),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 16),
          cards[2],
        ],
      );
    }

    // expanded, large, extraLarge
    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 16),
        Expanded(child: cards[1]),
        const SizedBox(width: 16),
        Expanded(child: cards[2]),
      ],
    );
  }

  Widget _buildStackedPreviews() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopOverduePreviewCard(
          overdueChildren: summary.topOverdueChildren,
          totalOverdueCount: summary.overdueCount,
        ),
        const SizedBox(height: 24),
        RecentChildrenPreviewCard(children: summary.recentChildren),
      ],
    );
  }

  Widget _buildSideBySidePreviews() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TopOverduePreviewCard(
            overdueChildren: summary.topOverdueChildren,
            totalOverdueCount: summary.overdueCount,
          ),
        ),
        const SizedBox(width: 24),
        Expanded(
          child: RecentChildrenPreviewCard(children: summary.recentChildren),
        ),
      ],
    );
  }
}

/// Fault-isolated consumer section for Upcoming Posyandu Schedules preview.
class _UpcomingSchedulesSection extends ConsumerWidget {
  const _UpcomingSchedulesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedulesAsync = ref.watch(dashboardUpcomingSchedulesProvider);

    return UpcomingSchedulesPreviewCard(
      schedulesAsync: schedulesAsync,
      onRetry: () =>
          ref.read(dashboardUpcomingSchedulesProvider.notifier).refresh(),
    );
  }
}

/// Immediate Error UI with Retry button when dashboard aggregation fails.
class _DashboardErrorView extends StatelessWidget {
  const _DashboardErrorView({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load field dashboard',
              style: theme.textTheme.titleMedium?.copyWith(
                color: colorScheme.error,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Could not retrieve recent children and overdue metrics. Please check your connection and try again.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('dashboard_retry_button'),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}
