import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/overdue_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import 'dashboard_card_list.dart';
import 'dashboard_section_header.dart';

/// Top-5 Overdue Children preview panel on the field dashboard.
///
/// Lists overdue children reusing [OverdueCard]:
/// - Taps through to `/children/:id` via `context.push('/children/$id')`
/// - "Record Visit" action via [onRecordVisit] (or `/children/:id/visits/new`)
/// - "View All Overdue" link navigating to `/overdue` via `context.go('/overdue')`
/// - Celebratory zero-overdue state when list is empty.
class TopOverduePreviewCard extends StatelessWidget {
  const TopOverduePreviewCard({
    super.key,
    required this.overdueChildren,
    required this.totalOverdueCount,
    this.onRecordVisit,
  });

  final List<OverdueChild> overdueChildren;
  final int totalOverdueCount;
  final ValueChanged<String>? onRecordVisit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return DashboardCardList(
      header: DashboardSectionHeader(
        title: l10n.homeTopOverdueTitle,
        buttonKey: const Key('view_all_overdue_button'),
        onViewAll: () => context.go('/overdue'),
        actionColor: totalOverdueCount > 0 ? tokens.crimson : null,
      ),

      itemCount: overdueChildren.length,
      empty: _buildEmptyState(context, typography),
      itemBuilder: (index, layout) {
        final child = overdueChildren[index];
        return OverdueCard(
          child: child,
          layout: layout,
          recordVisitLabel: l10n.childDetailVisit,
          recordVisitIcon: RemixIcons.add_line,
          onTap: () => context.push('/children/${child.id}'),
          onRecordVisit: () {
            if (onRecordVisit != null) {
              onRecordVisit!(child.id);
            } else {
              context.push('/children/${child.id}/visits/new');
            }
          },
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context, FTypography typography) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;

    return FCard(
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: tokens.paperAlt,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: [
            Icon(
              RemixIcons.sparkling_line,
              size: 40,
              color: context.clinicalColors.upToDate,
            ),
            const SizedBox(height: 10),
            Text(
              l10n.homeTopOverdueEmptyTitle,
              style: AppTheme.displayTextStyle(
                context,
                fontSize: 15,
                color: context.clinicalColors.upToDate,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.homeTopOverdueEmptyMessage,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
