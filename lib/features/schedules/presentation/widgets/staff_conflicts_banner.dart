import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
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
    final tokens = context.visualTokens;

    return Container(
      key: const Key('staff_conflicts_banner'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.coralSoft,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 16 : tokens.cardRadius,
        ),
        border: Border.all(
          color: tokens.isSoft ? tokens.dangerBorder : tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tokens.dangerIconBg,
                  borderRadius: BorderRadius.circular(
                    tokens.isSoft ? 10 : tokens.innerRadius,
                  ),
                  border: tokens.isSoft
                      ? null
                      : Border.all(color: tokens.borderColor, width: 1.25),
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: tokens.crimson,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Staff Scheduling Conflict Detected',
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: 15,
                    color: tokens.crimson,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...conflicts.map((conflict) {
            return InkWell(
              onTap: () => onConflictTap(conflict.conflictingScheduleId),
              borderRadius: BorderRadius.circular(
                tokens.isSoft ? 8 : tokens.innerRadius,
              ),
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
                            color: tokens.crimson,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: tokens.crimson,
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
