import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Top-5 Overdue Children preview panel on the field dashboard.
///
/// Lists overdue children with:
/// - Initials avatar
/// - Child name
/// - Medical Record ID (`medicalRecordNumber`)
/// - Days overdue
/// - Missed vaccine doses
/// - Taps through to `/children/:id` via `context.push('/children/$id')`
/// - "View All Overdue" link navigating to `/overdue` via `context.go('/overdue')`
/// - Celebratory zero-overdue state when list is empty.
class TopOverduePreviewCard extends StatelessWidget {
  const TopOverduePreviewCard({
    super.key,
    required this.overdueChildren,
    required this.totalOverdueCount,
  });

  final List<OverdueChild> overdueChildren;
  final int totalOverdueCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;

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
                  Icon(
                    Icons.assignment_late_rounded,
                    color: totalOverdueCount > 0
                        ? clinicalColors.overdue
                        : tokens.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Top Overdue Children',
                      style: AppTheme.displayTextStyle(context, fontSize: 16),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              TextButton(
                key: const Key('view_all_overdue_button'),
                onPressed: () => context.go('/overdue'),
                style: TextButton.styleFrom(
                  foregroundColor: totalOverdueCount > 0
                      ? tokens.crimson
                      : null,
                ),
                child: const Text('View All Overdue'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (overdueChildren.isEmpty)
            _buildEmptyState(context, theme)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: overdueChildren.length,
              separatorBuilder: (context, index) =>
                  Divider(height: 16, color: tokens.divider),
              itemBuilder: (context, index) {
                final child = overdueChildren[index];
                return _buildChildTile(context, theme, child, clinicalColors);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    final tokens = context.visualTokens;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 14 : tokens.innerRadius,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.celebration_rounded,
            size: 40,
            color: context.clinicalColors.upToDate,
          ),
          const SizedBox(height: 10),
          Text(
            'All Immunizations Up to Date!',
            style: AppTheme.displayTextStyle(
              context,
              fontSize: 15,
              color: context.clinicalColors.upToDate,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'No children in your catchment area are currently overdue for vaccinations.',
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildChildTile(
    BuildContext context,
    ThemeData theme,
    OverdueChild child,
    ClinicalStatusColors clinicalColors,
  ) {
    final tokens = context.visualTokens;
    final missedVaccines = child.overdueDoses.isNotEmpty
        ? child.overdueDoses.map((d) => d.vaccineName).join(', ')
        : 'Scheduled doses';

    return InkWell(
      key: Key('overdue_item_${child.id}'),
      borderRadius: BorderRadius.circular(
        tokens.isSoft ? 12 : tokens.innerRadius,
      ),
      onTap: () => context.push('/children/${child.id}'),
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
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    child.medicalRecordId,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tokens.inkMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.vaccines_rounded,
                        size: 13,
                        color: tokens.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          missedVaccines,
                          style: theme.textTheme.bodySmall?.copyWith(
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: clinicalColors.overdueContainer,
                borderRadius: BorderRadius.circular(tokens.badgeRadius),
                border: Border.all(
                  color: tokens.isSoft
                      ? clinicalColors.overdue.withValues(alpha: 0.3)
                      : tokens.borderColor,
                  width: tokens.isSoft ? 1 : 1.25,
                ),
              ),
              child: Text(
                '${child.daysOverdue}d overdue',
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: clinicalColors.onOverdueContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
