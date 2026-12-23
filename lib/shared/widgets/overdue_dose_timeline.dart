import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../core/l10n/l10n_extensions.dart';
import '../models/overdue.dart';
import '../utils/clinical_formatters.dart';
import 'dose_timeline.dart';

/// Displays overdue vaccine doses using the shared [DoseTimeline] widget.
class OverdueDoseTimeline extends StatelessWidget {
  const OverdueDoseTimeline({
    super.key,
    required this.doses,
    required this.preview,
  });

  final List<OverdueChildDose> doses;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    if (doses.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final date = DateFormat.yMMMd(l10n.localeName);
    // Sort a copy so opening the sheet never changes the roster order.
    final sorted = doses.toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));

    final items = [
      for (final dose in sorted)
        DoseTimelineItem(
          title: l10n.visitVaccineDoseTitle(dose.vaccineName, dose.doseNumber),
          subtitle: [
            date.format(dose.dueDate),
            if (dose.daysOverdue != null)
              formatOverdueDuration(dose.daysOverdue!, l10n: l10n),
          ].join(' · '),
          tone: DoseTimelineTone.overdue,
        ),
    ];

    return DoseTimeline(
      heading: l10n.homeMissedDoses,
      items: items,
      preview: preview,
    );
  }
}
