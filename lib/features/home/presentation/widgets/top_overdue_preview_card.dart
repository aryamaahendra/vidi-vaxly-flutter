import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Top-5 Overdue Children preview panel on the field dashboard.
///
/// Lists overdue children with:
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
    final clinicalColors = context.clinicalColors;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Padding(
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
                          : theme.colorScheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'Top Overdue Children',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                TextButton(
                  key: const Key('view_all_overdue_button'),
                  onPressed: () => context.go('/overdue'),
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
                separatorBuilder: (context, index) => Divider(
                  height: 16,
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.4,
                  ),
                ),
                itemBuilder: (context, index) {
                  final child = overdueChildren[index];
                  return _buildChildTile(context, theme, child, clinicalColors);
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.celebration_rounded,
            size: 44,
            color: context.clinicalColors.upToDate,
          ),
          const SizedBox(height: 12),
          Text(
            'All Immunizations Up to Date!',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.clinicalColors.upToDate,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'No children in your catchment area are currently overdue for vaccinations.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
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
    // Collect missed vaccine names (e.g., "Polio 2, DPT-HB-Hib 1")
    final missedVaccines = child.overdueDoses.isNotEmpty
        ? child.overdueDoses.map((d) => d.vaccineName).join(', ')
        : 'Scheduled doses';

    return InkWell(
      key: Key('overdue_item_${child.id}'),
      borderRadius: BorderRadius.circular(10),
      onTap: () => context.push('/children/${child.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    child.name,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    child.medicalRecordId,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.vaccines_rounded,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          missedVaccines,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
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
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: clinicalColors.overdueContainer,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: clinicalColors.overdue.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                '${child.daysOverdue}d overdue',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.bold,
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
