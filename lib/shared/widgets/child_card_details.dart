import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../l10n/enum_localizer.dart';
import '../models/child_list_item.dart';
import '../utils/clinical_formatters.dart';
import 'status_badge.dart';

/// Home shows the full summary without opening the child's record.
class ChildCardDetails extends StatelessWidget {
  const ChildCardDetails({super.key, required this.child, required this.badge});

  final ChildListItem child;
  final StatusBadge? badge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final age = formatChildAge(child.dateOfBirth, l10n: l10n);
    final date = DateFormat('dd/MM/yyyy', l10n.localeName);
    final series = child.immunizationStatus?.seriesCompletion;
    final divider = FDivider(
      style: .delta(
        color: context.visualTokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );
    final rows = [
      _Detail(
        RemixIcons.shield_check_line,
        l10n.childrenColStatus,
        l10n.commonUnknown,
        badge: badge,
      ),
      _Detail(
        RemixIcons.cake_2_line,
        l10n.growthTableColAge,
        '$age (${date.format(child.dateOfBirth)})',
      ),
      _Detail(
        RemixIcons.user_line,
        l10n.childrenColSex,
        child.sex.localizedLabel(l10n),
        numeric: false,
      ),
      _Detail(
        RemixIcons.syringe_line,
        l10n.homeChildSeries,
        series == null
            ? '—'
            : '${series.completedSeries}/${series.totalSeries}',
        progress: series != null && series.totalSeries > 0
            ? (series.completedSeries / series.totalSeries).clamp(0.0, 1.0)
            : null,
      ),
      _Detail(
        RemixIcons.calendar_check_line,
        l10n.homeChildLastVisit,
        child.lastVisitDate == null
            ? l10n.childCardNoVisits
            : date.format(child.lastVisitDate!),
      ),
      _Detail(
        RemixIcons.parent_line,
        l10n.roleGuardian,
        child.guardians.firstOrNull?.name ?? l10n.childCardNoGuardian,
        numeric: false,
      ),
      _Detail(
        RemixIcons.map_pin_line,
        l10n.childrenColWilayah,
        child.wilayah.name,
        numeric: false,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) ...[
          if (index > 0) divider,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: row,
          ),
        ],
        const SizedBox(height: 6),
      ],
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail(
    this.icon,
    this.label,
    this.value, {
    this.numeric = true,
    this.progress,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool numeric;
  final double? progress;
  final StatusBadge? badge;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final style = context.theme.typography.body.xs;
    final title = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Icon(icon, size: 16, color: tokens.inkMuted),
        Flexible(
          child: Text(label, style: style.copyWith(color: tokens.inkMuted)),
        ),
      ],
    );
    final data =
        badge ??
        Text(
          value,
          style: numeric
              ? AppTheme.monoTextStyle(
                  context,
                  fontSize: style.fontSize,
                  color: tokens.ink,
                  fontWeight: FontWeight.w600,
                )
              : style.copyWith(color: tokens.ink, fontWeight: FontWeight.w600),
        );
    final pair = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [title, data],
    );
    if (progress == null) return pair;

    final bar = FDeterminateProgress(value: progress!);
    return LayoutBuilder(
      builder: (context, box) {
        // Give the bar its own line when scaled text needs the row.
        final textSize = MediaQuery.textScalerOf(context)
            .scale(style.fontSize!);
        if (box.maxWidth < 18 * textSize) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [pair, bar],
          );
        }
        return Row(
          spacing: 10,
          children: [
            Expanded(child: title),
            SizedBox(width: 64, child: bar),
            data,
          ],
        );
      },
    );
  }
}
