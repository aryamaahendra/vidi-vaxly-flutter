import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Recent Children preview panel on the field dashboard.
///
/// Lists the 5 most recent children with:
/// - Initials avatar
/// - Child name
/// - Wilayah name
/// - Immunization Status badge
/// - Taps through to `/children/:id` via `context.push('/children/$id')`
/// - "View All Children" link navigating to `/children` via `context.go('/children')`
/// - Clean empty state when no children exist.
class RecentChildrenPreviewCard extends StatelessWidget {
  const RecentChildrenPreviewCard({super.key, required this.children});

  final List<ChildListItem> children;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(FLucideIcons.baby, color: tokens.primary, size: 20),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Recent Children',
                      style: AppTheme.displayTextStyle(context, fontSize: 16),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              LayoutBuilder(
                builder: (context, constraints) => FButton(
                  key: const Key('view_all_children_button'),
                  variant: .ghost,
                  onPress: () => context.go('/children'),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (constraints.maxWidth - 24).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: const Text(
                      'View All Children',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (children.isEmpty)
            _buildEmptyState(context, typography)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: children.length,
              separatorBuilder: (context, index) => const FDivider(),
              itemBuilder: (context, index) {
                final child = children[index];
                return _buildChildTile(context, typography, child);
              },
            ),
        ],
      ),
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

  Widget _buildChildTile(
    BuildContext context,
    FTypography typography,
    ChildListItem child,
  ) {
    final tokens = context.visualTokens;
    final status =
        child.immunizationStatus?.childOverallStatus ?? 'not_yet_due';

    return FTappable(
      key: Key('recent_child_item_${child.id}'),
      onPress: () => context.push('/children/${child.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InitialsAvatar(name: child.name, seed: child.id, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    child.name,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        FLucideIcons.mapPin,
                        size: 13,
                        color: tokens.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          child.wilayah.name,
                          style: typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            StatusBadge.fromStatus(status, compact: true),
          ],
        ),
      ),
    );
  }
}
