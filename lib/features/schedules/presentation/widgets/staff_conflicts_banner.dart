import 'package:flutter/material.dart';

import '../../../../shared/models/schedule_staff_conflict.dart';

/// Conditional warning callout when staff members are double booked.
class StaffConflictsBanner extends StatelessWidget {
  const StaffConflictsBanner({
    super.key,
    required this.conflicts,
    required this.onConflictTap,
  });

  final List<ScheduleStaffConflict> conflicts;
  final ValueChanged<String> onConflictTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warningColor = theme.colorScheme.error;

    return Container(
      key: const Key('staff_conflicts_banner'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warningColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: warningColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Staff Scheduling Conflict Detected',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...conflicts.map((conflict) {
            return InkWell(
              onTap: () => onConflictTap(conflict.conflictingScheduleId),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${conflict.staffName} is also assigned to ${conflict.conflictingFacilityName} (${conflict.formattedConflictTime})',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
