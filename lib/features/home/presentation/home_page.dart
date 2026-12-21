import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../data/models/dashboard_summary.dart';
import 'providers/dashboard_providers.dart';
import 'widgets/dashboard_error_view.dart';
import 'widgets/dashboard_kpi_card.dart';
import 'widgets/dashboard_quick_actions.dart';
import 'widgets/home_connectivity_card.dart';
import 'widgets/home_user_header.dart';
import 'widgets/no_facilities_warning_banner.dart';
import 'widgets/recent_children_preview_card.dart';
import 'widgets/top_overdue_preview_card.dart';
import 'widgets/upcoming_schedules_preview_card.dart';

/// Field Dashboard screen for AlDol healthcare staff.
///
/// Features:
/// - Inline user avatar header with refresh action
/// - Pull-to-refresh & Immediate Retry UI on request failure
/// - KPI Summary Cards (`Total Children`, `Overdue Children` with semantic tone when > 0, `Assigned Facilities`)
/// - 0-Facility banner for Staff users
/// - Side-by-side or stacked Top Overdue and Recent Children preview cards
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboardAsync = ref.watch(dashboardProvider);
    final session = ref.watch(sessionProvider);

    final user = switch (session) {
      SessionAuthenticated(:final user) => user,
      _ => null,
    };

    void onRefresh() {
      ref.read(dashboardProvider.notifier).refresh();
      ref.read(dashboardUpcomingSchedulesProvider.notifier).refresh();
    }

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: 6,
            bottom: context.floatingDockBottomPadding,
          ),
          child: ContentConstraint(
            maxWidth: 1200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 0, 14),
                  child: HomeUserHeader(
                    user: user,
                    onRefresh: onRefresh,
                    onProfileTap: () => context.go('/profile'),
                  ),
                ),
                // Keep connectivity controls visible even when roster reads fail
                // so users can leave manual offline mode without a deadlock.
                const HomeConnectivityCard(),
                const SizedBox(height: 14),
                dashboardAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: FCircularProgress()),
                  ),
                  error: (error, _) =>
                      DashboardErrorView(error: error, onRetry: onRefresh),
                  data: (summary) =>
                      _DashboardContent(summary: summary, user: user),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Content layout when dashboard summary has loaded.
class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.summary, required this.user});

  final DashboardSummary summary;
  final CurrentUser? user;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;

    // Check if authenticated user is Staff with 0 facilities
    final isStaffWithoutFacilities =
        user?.role == UserRole.staff && summary.assignedFacilityCount == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 0-facility warning callout
        if (isStaffWithoutFacilities) ...[
          const NoFacilitiesWarningBanner(),
          const SizedBox(height: 14),
        ],

        // KPI Summary Cards
        _buildKpiGrid(context, tokens, clinicalColors),
        const SizedBox(height: 14),

        // Prominent Quick-Action Controls
        const DashboardQuickActions(includeScanAction: true),
        const SizedBox(height: 16),

        // Fault-isolated Upcoming Posyandu Schedules Preview
        const _UpcomingSchedulesSection(),
        const SizedBox(height: 20),

        // Responsive Previews: Side-by-side on expanded+ (>=840px), stacked on compact/medium
        ResponsiveBuilder(
          compact: _buildStackedPreviews(context),
          medium: _buildStackedPreviews(context),
          expanded: _buildSideBySidePreviews(context),
        ),
      ],
    );
  }

  Widget _buildKpiGrid(
    BuildContext context,
    AppVisualTokens tokens,
    ClinicalStatusColors clinicalColors,
  ) {
    final l10n = context.l10n;
    final overdueTone = summary.overdueCount > 0;

    final cards = [
      DashboardKpiCard(
        key: const Key('kpi_total_children'),
        title: l10n.homeKpiTotalChildren,
        value: summary.totalChildren.toString(),
        icon: FLucideIcons.users,
        iconColor: tokens.primary,
        onTap: () => context.go('/children'),
      ),
      DashboardKpiCard(
        key: const Key('kpi_overdue_children'),
        title: l10n.homeKpiOverdueChildren,
        value: summary.overdueCount.toString(),
        icon: FLucideIcons.triangleAlert,
        iconColor: overdueTone ? clinicalColors.overdue : tokens.primary,
        valueColor: overdueTone ? clinicalColors.overdue : null,
        backgroundColor: overdueTone ? tokens.coralSoft : null,
        borderColor: overdueTone ? tokens.borderColor : null,
        onTap: () => context.go('/overdue'),
      ),
      DashboardKpiCard(
        key: const Key('kpi_assigned_facilities'),
        title: l10n.homeKpiAssignedFacilities,
        value: summary.assignedFacilityCount.toString(),
        icon: FLucideIcons.hospital,
        iconColor: summary.assignedFacilityCount == 0
            ? tokens.crimson
            : tokens.skyText,
        onTap: () => context.go('/profile'),
      ),
    ];

    // Base KPI layout on the actual available content width (after the 256px
    // sidebar on medium+ windows) and text scale so cards never squeeze to 0px.
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final width = constraints.maxWidth;

        if (width >= 560 * textScale) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 14),
              Expanded(child: cards[1]),
              const SizedBox(width: 14),
              Expanded(child: cards[2]),
            ],
          );
        }

        if (width >= 360 * textScale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 12),
              cards[2],
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            cards[0],
            const SizedBox(height: 12),
            cards[1],
            const SizedBox(height: 12),
            cards[2],
          ],
        );
      },
    );
  }

  void _onRecordVisit(BuildContext context, String childId) {
    if (summary.assignedFacilityCount == 0) {
      showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.cannotRecordVisitNoFacilities),
        icon: const Icon(FLucideIcons.alertCircle),
        variant: FToastVariant.destructive,
      );
      return;
    }
    context.push('/children/$childId/visits/new');
  }

  Widget _buildStackedPreviews(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopOverduePreviewCard(
          overdueChildren: summary.topOverdueChildren,
          totalOverdueCount: summary.overdueCount,
          onRecordVisit: (childId) => _onRecordVisit(context, childId),
        ),
        const SizedBox(height: 24),
        RecentChildrenPreviewCard(children: summary.recentChildren),
      ],
    );
  }

  Widget _buildSideBySidePreviews(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TopOverduePreviewCard(
            overdueChildren: summary.topOverdueChildren,
            totalOverdueCount: summary.overdueCount,
            onRecordVisit: (childId) => _onRecordVisit(context, childId),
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
