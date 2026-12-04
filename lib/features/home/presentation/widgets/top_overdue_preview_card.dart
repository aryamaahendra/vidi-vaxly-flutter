import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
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
    final typography = context.theme.typography;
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
                    FLucideIcons.triangleAlert,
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
              LayoutBuilder(
                builder: (context, constraints) => FButton(
                  key: const Key('view_all_overdue_button'),
                  variant: .ghost,
                  onPress: () => context.go('/overdue'),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (constraints.maxWidth - 24).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: Text(
                      'View All Overdue',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: totalOverdueCount > 0
                          ? TextStyle(color: tokens.crimson)
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (overdueChildren.isEmpty)
            _buildEmptyState(context, typography)
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: overdueChildren.length,
              separatorBuilder: (context, index) => const FDivider(),
              itemBuilder: (context, index) {
                final child = overdueChildren[index];
                return _buildChildTile(
                  context,
                  typography,
                  child,
                  clinicalColors,
                );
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
          Icon(
            FLucideIcons.partyPopper,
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
    OverdueChild child,
    ClinicalStatusColors clinicalColors,
  ) {
    final tokens = context.visualTokens;
    final missedVaccines = child.overdueDoses.isNotEmpty
        ? child.overdueDoses.map((d) => d.vaccineName).join(', ')
        : 'Scheduled doses';

    return FTappable(
      key: Key('overdue_item_${child.id}'),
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
                        FLucideIcons.syringe,
                        size: 13,
                        color: tokens.inkMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          missedVaccines,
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: clinicalColors.overdueContainer,
                borderRadius: BorderRadius.circular(tokens.badgeRadius),
                border: Border.all(color: tokens.borderColor, width: 1.25),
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
