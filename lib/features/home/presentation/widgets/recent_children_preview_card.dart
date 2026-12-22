import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/widgets/child_card.dart';
import 'dashboard_section_header.dart';

/// Recent Children preview panel on the field dashboard.
///
/// Lists the 5 most recent children reusing [ChildCard]:
/// - Taps through to `/children/:id` via `context.push('/children/$id')`
/// - "View All Children" link navigating to `/children` via `context.go('/children')`
/// - Clean empty state when no children exist.
class RecentChildrenPreviewCard extends StatelessWidget {
  const RecentChildrenPreviewCard({super.key, required this.children});

  final List<ChildListItem> children;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DashboardSectionHeader(
          title: l10n.homeRecentChildrenTitle,
          buttonKey: const Key('view_all_children_button'),
          onViewAll: () => context.go('/children'),
        ),
        const SizedBox(height: 12),
        if (children.isEmpty)
          _buildEmptyState(context, typography)
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child in children)
                ChildCard.home(
                  child: child,
                  onTap: () => context.push('/children/${child.id}'),
                ),
            ],
          ),
      ],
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
            Icon(RemixIcons.group_line, size: 40, color: tokens.inkMuted),
            const SizedBox(height: 10),
            Text(
              l10n.homeRecentChildrenEmptyTitle,
              style: AppTheme.displayTextStyle(context, fontSize: 15),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.homeRecentChildrenEmptyMessage,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
