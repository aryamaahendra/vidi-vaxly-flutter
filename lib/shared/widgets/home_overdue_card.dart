import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../l10n/enum_localizer.dart';
import '../models/overdue.dart';
import '../utils/clinical_formatters.dart';
import 'app_surface_card.dart';
import 'child_card_header.dart';
import 'child_detail_sheet.dart';
import 'child_summary_grid.dart';
import 'overdue_dose_timeline.dart';
import 'overdue_guardian_row.dart';
import 'status_badge.dart';

/// Compact overdue child card that opens a detail bottom sheet when tapped.
class HomeOverdueCard extends StatelessWidget {
  const HomeOverdueCard({
    super.key,
    required this.child,
    required this.lastVisit,
    required this.onDetail,
    required this.onRecordVisit,
  });

  final OverdueChild child;
  final DateTime? lastVisit;
  final VoidCallback onDetail;
  final VoidCallback onRecordVisit;

  Future<void> _open(BuildContext context) async {
    final action = await showChildDetailSheet(
      context: context,
      title: context.l10n.homeOverdueDetails,
      childId: child.id,
      body: _OverdueSummary(child: child, lastVisit: lastVisit, preview: false),
    );
    if (!context.mounted) return;
    switch (action) {
      case ChildDetailSheetAction.detail:
        onDetail();
      case ChildDetailSheetAction.visit:
        onRecordVisit();
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('overdue_card_${child.id}'),
        onTap: () => _open(context),
        child: _OverdueSummary(
          child: child,
          lastVisit: lastVisit,
          preview: true,
        ),
      ),
    );
  }
}

class _OverdueSummary extends StatelessWidget {
  const _OverdueSummary({
    required this.child,
    required this.lastVisit,
    required this.preview,
  });

  final OverdueChild child;
  final DateTime? lastVisit;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat.yMMMd(l10n.localeName);
    final status = StatusBadge(
      key: Key('overdue_badge_${child.id}'),
      type: StatusBadgeType.overdue,
      compact: true,
      label: formatOverdueDuration(child.daysOverdue, l10n: l10n),
    );
    final divider = FDivider(
      style: .delta(
        color: context.visualTokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );
    final heading = context.theme.typography.body.sm.copyWith(
      fontWeight: FontWeight.w700,
    );
    final age = ChildSummaryField(
      l10n.growthTableColAge,
      formatChildAge(child.dateOfBirth, l10n: l10n),
      numeric: true,
    );
    final sex = ChildSummaryField(
      l10n.childrenColSex,
      child.sex.localizedLabel(l10n),
    );
    final visit = ChildSummaryField(
      l10n.homeChildLastVisit,
      lastVisit == null ? '—' : date.format(lastVisit!),
      numeric: true,
    );
    final location = ChildSummaryField(
      l10n.childrenColWilayah,
      child.wilayahName.isEmpty ? '—' : child.wilayahName,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: preview ? 12 : 20,
      children: [
        ChildCardHeader(
          id: child.id,
          name: child.name,
          recordLabel: child.medicalRecordId,
          compactIdentity: true,
          status: preview ? null : status,
        ),
        if (preview) ...[
          divider,
          ChildSummaryPair(
            ChildSummaryField(l10n.childrenColStatus, '', badge: status),
            age,
          ),
          ChildSummaryPair(
            sex,
            ChildSummaryField(
              l10n.homeGuardianParent,
              child.guardians.firstOrNull?.name ?? '—',
            ),
          ),
          ChildSummaryPair(location, visit),
        ] else ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.homeChildInfo, style: heading),
              ChildSummaryPair(age, sex),
              ChildSummaryPair(
                ChildSummaryField(
                  l10n.childDemoDateOfBirth,
                  date.format(child.dateOfBirth),
                  numeric: true,
                ),
                visit,
              ),
              location,
              ChildSummaryField(
                l10n.visitFacilityReadonlyLabel,
                child.facilityName ?? '—',
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.homeGuardianParent, style: heading),
              if (child.guardians.isEmpty) Text(l10n.guardiansEmpty),
              for (final (i, guardian) in child.guardians.indexed)
                OverdueGuardianRow(
                  guardian: guardian,
                  copyButtonKey: Key(
                    i == 0
                        ? 'copy_phone_${child.id}'
                        : 'copy_phone_${child.id}_$i',
                  ),
                ),
            ],
          ),
        ],
        if (child.overdueDoses.isNotEmpty) ...[
          if (preview) divider,
          OverdueDoseTimeline(doses: child.overdueDoses, preview: preview),
        ],
      ],
    );
  }
}
