import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/schedule_staff_conflict.dart';

/// Conditional danger callout when assigned staff members are double booked.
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

    return FAlert(
      key: const Key('staff_conflicts_banner'),
      variant: .destructive,
      liveRegion: true,
      clipBehavior: Clip.antiAlias,
      style: .delta(
        padding: .value(const EdgeInsets.all(14)),
        iconStyle: .value(IconThemeData(color: tokens.crimson, size: 34)),
        titleTextStyle: .value(
          AppTheme.displayTextStyle(
            context,
            fontSize: 15,
            color: tokens.crimson,
          ),
        ),
        subtitleTextStyle: .value(
          typography.body.sm.copyWith(color: tokens.crimson),
        ),
        decoration: .value(
          BoxDecoration(
            color: tokens.coralSoft,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
      ),
      icon: ExcludeSemantics(
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: tokens.dangerIconBg,
            borderRadius: BorderRadius.circular(tokens.innerRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
          child: Icon(RemixIcons.alert_line, color: tokens.crimson, size: 18),
        ),
      ),
      title: Text(l10n.scheduleStaffConflictTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final conflict in conflicts)
            FTappable(
              onPress: () => onConflictTap(conflict.conflictingScheduleId),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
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
                      ExcludeSemantics(
                        child: Icon(
                          RemixIcons.arrow_right_s_line,
                          size: 16,
                          color: tokens.crimson,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
