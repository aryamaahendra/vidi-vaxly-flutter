import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';

import '../../app/forui_wrapper.dart';
import 'status_badge.dart';

Widget _badgeWrapper(Widget child) {
  return ForuiWrapper(
    child: Center(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  );
}

@Preview(name: 'Up to Date', group: 'Clinical Status Badges')
Widget upToDateBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('up_to_date'));

@Preview(name: 'Complete for Age', group: 'Clinical Status Badges')
Widget completeForAgeBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('complete_for_age'));

@Preview(name: 'Overdue', group: 'Clinical Status Badges')
Widget overdueBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('overdue'));

@Preview(name: 'Not Yet Due', group: 'Clinical Status Badges')
Widget notYetDueBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('not_yet_due'));

@Preview(name: 'Committed Visit', group: 'Clinical Status Badges')
Widget committedBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('COMMITTED'));

@Preview(name: 'Uncommitted Visit', group: 'Clinical Status Badges')
Widget uncommittedBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('UNCOMMITTED'));
