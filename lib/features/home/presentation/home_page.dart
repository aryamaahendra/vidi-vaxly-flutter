import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../data/models/dashboard_summary.dart';
import 'providers/dashboard_providers.dart';
import 'widgets/dashboard_error_view.dart';
import 'widgets/home_bento_grid.dart';
import 'widgets/home_connectivity_card.dart';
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
            top: 16,
            bottom: context.floatingDockBottomPadding,
          ),
          child: ContentConstraint(
            maxWidth: 1200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Merged B2 header: user info + connectivity controls kept
                // visible even when roster reads fail so users can leave manual
                // offline mode without a deadlock.
                HomeConnectivityCard(
                  user: user,
                  onRefresh: onRefresh,
                  onProfileTap: () => context.go('/profile'),
                ),
                const SizedBox(height: 20),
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
    // Check if authenticated user is Staff with 0 facilities
    final isStaffWithoutFacilities =
        user?.role == UserRole.staff && summary.assignedFacilityCount == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 0-facility warning callout
        if (isStaffWithoutFacilities) ...[
          const NoFacilitiesWarningBanner(),
          const SizedBox(height: 20),
        ],

        // V1 Unified 2×2 Bento (Scan + clickable stats) with live T1–T4 switch
        HomeBentoGrid(summary: summary),
        const SizedBox(height: 24),

        // Fault-isolated Upcoming Posyandu Schedules Preview
        const _UpcomingSchedulesSection(),
        const SizedBox(height: 28),

        // Responsive Previews: Side-by-side on expanded+ (>=840px), stacked on compact/medium
        ResponsiveBuilder(
          compact: _buildStackedPreviews(context),
          medium: _buildStackedPreviews(context),
          expanded: _buildSideBySidePreviews(context),
        ),
      ],
    );
  }

  void _onRecordVisit(BuildContext context, String childId) {
    if (summary.assignedFacilityCount == 0) {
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

  Widget _buildStackedPreviews(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TopOverduePreviewCard(
          overdueChildren: summary.topOverdueChildren,
          recentChildren: summary.recentChildren,
          totalOverdueCount: summary.overdueCount,
          onRecordVisit: (childId) => _onRecordVisit(context, childId),
        ),
        const SizedBox(height: 28),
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
            recentChildren: summary.recentChildren,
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
