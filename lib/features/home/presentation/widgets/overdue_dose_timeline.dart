import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/utils/clinical_formatters.dart';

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
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;
    final date = DateFormat.yMMMd(l10n.localeName);
    // Sort a copy so opening the sheet never changes the roster order.
    final sorted = doses.toList()
      ..sort((a, b) => b.dueDate.compareTo(a.dueDate));
    final collapse = preview && sorted.length > 3;
    final visible = collapse ? [sorted.first, null, sorted.last] : sorted;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${l10n.homeMissedDoses} (${sorted.length})',
          style: body.sm.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        for (final (index, dose) in visible.indexed)
          Stack(
            children: [
              if (index < visible.length - 1)
                Positioned(
                  left: 14,
                  top: 28,
                  bottom: 0,
                  child: FDivider(
                    axis: .vertical,
                    style: .delta(
                      color: tokens.divider,
                      width: 1,
                      padding: .value(EdgeInsets.zero),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: index == visible.length - 1 ? 0 : 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 10,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.coralSoft,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          dose == null
                              ? RemixIcons.more_line
                              : RemixIcons.syringe_line,
                          size: 16,
                          color: tokens.crimson,
                        ),
                      ),
                    ),
                    Expanded(
                      child: dose == null
                          ? Text(
                              l10n.homeMoreDoses(sorted.length - 2),
                              style: body.sm.copyWith(color: tokens.inkMuted),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.visitVaccineDoseTitle(
                                    dose.vaccineName,
                                    dose.doseNumber,
                                  ),
                                  style: body.sm.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  [
                                    date.format(dose.dueDate),
                                    if (dose.daysOverdue != null)
                                      formatOverdueDuration(
                                        dose.daysOverdue!,
                                        l10n: l10n,
                                      ),
                                  ].join(' · '),
                                  style: AppTheme.monoTextStyle(
                                    context,
                                    fontSize: body.xs.fontSize,
                                    color: tokens.crimson,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}
