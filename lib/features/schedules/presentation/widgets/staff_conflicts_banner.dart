import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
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
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('staff_conflicts_banner'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.coralSoft,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(
            color: tokens.borderColor,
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
                    borderRadius: BorderRadius.circular(tokens.innerRadius),
                    border: Border.all(color: tokens.borderColor, width: 1.25),
                  ),
                  child: Icon(
                    RemixIcons.alert_line,
                    color: tokens.crimson,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.scheduleStaffConflictTitle,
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
              return FTappable(
                onPress: () => onConflictTap(conflict.conflictingScheduleId),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.scheduleStaffConflictItem(
                              conflict.staffName,
                              conflict.conflictingFacilityName,
                              conflict.formattedConflictTime,
                            ),
                            style: typography.body.sm.copyWith(
                              color: tokens.crimson,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          RemixIcons.arrow_right_s_line,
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
      ),
    );
  }
}
