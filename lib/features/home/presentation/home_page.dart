import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_hero_card.dart';
import '../../../../shared/widgets/appearance_switcher.dart';
import '../../../../shared/widgets/brand_mark.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/initials_avatar.dart';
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
/// - Pull-to-refresh & AppBar refresh action with `BrandMark` and `CompactAppearanceButton`
/// - Immediate Retry UI on request failure
/// - Soft Care greeting hero with `Scan KMS Card` CTA (Classic keeps it in Quick Actions)
/// - KPI Summary Cards (`Total Children`, `Overdue Children` with semantic tone when > 0, `Assigned Facilities`)
/// - 0-Facility banner for Staff users
/// - Side-by-side or stacked Top Overdue and Recent Children preview cards
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final session = ref.watch(sessionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            BrandMark(size: 28),
            SizedBox(width: 10),
            Flexible(
              child: Text('Home Dashboard', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          const CompactAppearanceButton(iconOnly: true),
          const SizedBox(width: 4),
          IconButton(
            key: const Key('dashboard_refresh_button'),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh Dashboard',
            onPressed: () {
              ref.read(dashboardProvider.notifier).refresh();
              ref.read(dashboardUpcomingSchedulesProvider.notifier).refresh();
            },
          ),
          const SizedBox(width: 4),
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
              padding: const EdgeInsets.symmetric(vertical: 16),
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
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;

    final user = switch (session) {
      SessionAuthenticated(:final user) => user,
      _ => null,
    };

    // Check if authenticated user is Staff with 0 facilities
    final isStaffWithoutFacilities =
        user != null &&
        user.role == UserRole.staff &&
        summary.assignedFacilityCount == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Greeting Hero (Soft Care) or Editorial Header Strip (Classic)
        _DashboardGreetingHeader(user: user),
        const SizedBox(height: 14),

        // 0-facility warning callout
        if (isStaffWithoutFacilities) ...[
          const NoFacilitiesWarningBanner(),
          const SizedBox(height: 14),
        ],

        // KPI Summary Cards
        _buildKpiGrid(context, theme, tokens, clinicalColors),
        const SizedBox(height: 14),

        // Prominent Quick-Action Controls (omit Scan KMS Card in Soft Care since Hero has it)
        DashboardQuickActions(includeScanAction: !tokens.isSoft),
        const SizedBox(height: 16),

        // Fault-isolated Upcoming Posyandu Schedules Preview
        const _UpcomingSchedulesSection(),
        const SizedBox(height: 20),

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
    AppVisualTokens tokens,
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
        iconColor: tokens.primary,
        onTap: () => context.go('/children'),
      ),
      DashboardKpiCard(
        key: const Key('kpi_overdue_children'),
        title: 'Overdue Children',
        value: summary.overdueCount.toString(),
        icon: Icons.assignment_late_rounded,
        iconColor: overdueTone ? clinicalColors.overdue : tokens.primary,
        valueColor: overdueTone ? clinicalColors.overdue : null,
        backgroundColor: overdueTone ? tokens.coralSoft : null,
        borderColor: overdueTone
            ? (tokens.isSoft ? tokens.dangerBorder : tokens.borderColor)
            : null,
        onTap: () => context.go('/overdue'),
      ),
      DashboardKpiCard(
        key: const Key('kpi_assigned_facilities'),
        title: 'Assigned Facilities',
        value: summary.assignedFacilityCount.toString(),
        icon: Icons.local_hospital_rounded,
        iconColor: summary.assignedFacilityCount == 0
            ? tokens.crimson
            : tokens.skyText,
        onTap: () => context.go('/profile'),
      ),
    ];

    // Responsive arrangement for the 3 KPI cards:
    // On compact: column of 3 cards
    // On medium: 2 on row 1, 1 spanning on row 2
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

    // medium, expanded, large, extraLarge
    return Row(
      children: [
        Expanded(child: cards[0]),
        const SizedBox(width: 14),
        Expanded(child: cards[1]),
        const SizedBox(width: 14),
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

class _DashboardGreetingHeader extends StatelessWidget {
  const _DashboardGreetingHeader({required this.user});

  final CurrentUser? user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final scopeLabel = user?.role == UserRole.admin
        ? 'District Overview'
        : 'Field Catchment';
    final subtitle = user != null ? '$scopeLabel · ${user!.name}' : scopeLabel;

    if (!tokens.isSoft) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Clinical Dashboard',
            style: AppTheme.displayTextStyle(context, fontSize: 22),
          ),
        ],
      );
    }

    final ctaButton = Material(
      color: tokens.heroCtaBg,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('quick_action_scan'),
        onTap: () => context.go('/scan'),
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: context.isCompact
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tokens.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    size: 18,
                    color: tokens.primarySoftText,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    'Scan KMS Card',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: tokens.heroCtaText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: tokens.heroCtaText,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return AppHeroCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackVertically =
              context.isCompact || constraints.maxWidth < 480;
          if (stackVertically) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.heroMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Clinical Dashboard',
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: 21,
                              color: tokens.heroText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (user != null) ...[
                      const SizedBox(width: 12),
                      InitialsAvatar(
                        name: user!.name,
                        seed: user!.id,
                        size: 40,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                ctaButton,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (user != null) ...[
                InitialsAvatar(name: user!.name, seed: user!.id, size: 42),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.heroMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Clinical Dashboard',
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: 21,
                        color: tokens.heroText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              ctaButton,
            ],
          );
        },
      ),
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
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ContentConstraint(
          maxWidth: 460,
          child: AppAlertBanner(
            tone: AppAlertTone.danger,
            title: 'Failed to load field dashboard',
            message: 'Could not retrieve recent children and overdue metrics. Please check your connection and try again.',
            action: FilledButton.icon(
              key: const Key('dashboard_retry_button'),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
              onPressed: onRetry,
            ),
          ),
        ),
      ),
    );
  }
}
