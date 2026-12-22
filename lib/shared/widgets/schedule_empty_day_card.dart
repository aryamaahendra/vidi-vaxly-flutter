import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../models/posyandu_schedule.dart';

/// Empty-day card shown when the selected date on a Posyandu schedule line
/// calendar has no sessions, with an optional button to jump to the next
/// scheduled date within the visible window.
class ScheduleEmptyDayCard extends StatelessWidget {
  const ScheduleEmptyDayCard({
    super.key,
    required this.selectedDate,
    required this.nextScheduledDate,
    required this.onJumpToDate,
    this.cardKey,
    this.jumpButtonKey,
  });

  final DateTime selectedDate;
  final DateTime? nextScheduledDate;
  final ValueChanged<DateTime> onJumpToDate;
  final Key? cardKey;
  final Key? jumpButtonKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final formattedSelected = formatUtcDate(selectedDate, l10n: l10n);

    return FCard(
      key: cardKey,
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: tokens.paperAlt,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                RemixIcons.calendar_line,
                size: 32,
                color: tokens.inkMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.homeSchedulesEmptyDayMessage(formattedSelected),
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
              textAlign: TextAlign.center,
            ),
            if (nextScheduledDate != null) ...[
              const SizedBox(height: 10),
              FButton(
                key: jumpButtonKey,
                variant: .ghost,
                size: .sm,
                onPress: () => onJumpToDate(nextScheduledDate!),
                suffix: const Icon(RemixIcons.arrow_right_line, size: 16),
                child: Flexible(
                  child: Text(
                    l10n.homeSchedulesJumpToNext(
                      formatUtcDate(nextScheduledDate!, l10n: l10n),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
