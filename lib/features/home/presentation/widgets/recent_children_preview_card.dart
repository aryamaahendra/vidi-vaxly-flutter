import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/widgets/child_card.dart';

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
    final typography = context.theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Recent Children',
                style: AppTheme.displayTextStyle(context, fontSize: 16),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            FButton(
              key: const Key('view_all_children_button'),
              variant: .ghost,
              onPress: () => context.go('/children'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: 16,
                    ).copyWith(fontWeight: FontWeight.normal),
                  ),
                  const SizedBox(width: 4),
                  const Icon(FLucideIcons.arrowRight, size: 16),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (children.isEmpty)
          _buildEmptyState(context, typography)
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final child in children)
                ChildCard(
                  child: child,
                  onTap: () => context.push('/children/${child.id}'),
                ),
            ],
          ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, FTypography typography) {
    final tokens = context.visualTokens;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.innerRadius),
      ),
      child: Column(
        children: [
          Icon(FLucideIcons.users, size: 40, color: tokens.inkMuted),
          const SizedBox(height: 10),
          Text(
            'No Children Registered',
            style: AppTheme.displayTextStyle(context, fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Tap "Register Child" to enroll children into the vaccination program.',
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
