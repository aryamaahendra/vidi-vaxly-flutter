import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import 'package:my_app/app/theme.dart';
import 'package:my_app/shared/widgets/status_badge.dart';

Widget _badgeWrapper(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(
      body: Center(
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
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

@Preview(name: 'Uncommitted Draft Visit', group: 'Clinical Status Badges')
Widget uncommittedBadgePreview() =>
    _badgeWrapper(StatusBadge.fromStatus('UNCOMMITTED'));
