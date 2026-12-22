import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../l10n/app_localizations.dart';
import '../models/overdue.dart';
import '../utils/clinical_formatters.dart';
import 'child_card_facts.dart';
import 'child_card_header.dart';

List<CardFact> overduePreviewFacts(
  OverdueChild child,
  ChildCardLayout layout,
  AppLocalizations l10n,
) {
  final date = DateFormat.yMMMd(l10n.localeName);
  final doses = child.overdueDoses.toList()
    ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return [
    for (final dose in doses)
      CardFact(
        RemixIcons.syringe_line,
        l10n.scheduleDoseDueTooltip(date.format(dose.dueDate)),
        [
          if (layout == ChildCardLayout.mosaic)
            '${dose.vaccineName}\n${l10n.syncDuplicateDoseValue(dose.doseNumber.toString())}'
          else
            l10n.visitVaccineDoseTitle(dose.vaccineName, dose.doseNumber),
          if (dose.daysOverdue != null)
            formatOverdueDaysShort(dose.daysOverdue!, l10n: l10n),
        ].join(' · '),
      ),
  ];
}
