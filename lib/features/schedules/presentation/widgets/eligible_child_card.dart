import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/child_card_header.dart';
import '../../../../shared/widgets/child_detail_sheet.dart';
import '../../../../shared/widgets/child_summary_grid.dart';
import '../../../../shared/widgets/dose_timeline.dart';
import '../../../../shared/widgets/overdue_guardian_row.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Opens the reusable detail bottom sheet for an [EligibleChild] on a schedule.
Future<void> showEligibleChildSheet({
  required BuildContext context,
  required EligibleChild child,
  required VoidCallback onDetail,
  required VoidCallback onRecordVisit,
  DateTime? sessionDate,
}) async {
  final action = await showChildDetailSheet(
    context: context,
    title: context.l10n.homeOverdueDetails,
    childId: child.canonicalChildId,
    body: _EligibleChildSummary(
      child: child,
      sessionDate: sessionDate,
      preview: false,
    ),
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

/// Compact card for an eligible child matching [HomeOverdueCard]'s layout.
///
/// Tapping the card opens [showEligibleChildSheet] with full child info,
/// copyable guardian contact, dose timeline, and Detail / Record Visit actions.
class EligibleChildCard extends StatelessWidget {
  const EligibleChildCard({
    super.key,
    required this.child,
    required this.onDetail,
    required this.onRecordVisit,
    this.sessionDate,
  });

  final EligibleChild child;
  final VoidCallback onDetail;
  final VoidCallback onRecordVisit;
  final DateTime? sessionDate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('eligible_child_card_${child.canonicalChildId}'),
        onTap: () => showEligibleChildSheet(
          context: context,
          child: child,
          sessionDate: sessionDate,
          onDetail: onDetail,
          onRecordVisit: onRecordVisit,
        ),
        child: _EligibleChildSummary(
          child: child,
          sessionDate: sessionDate,
          preview: true,
        ),
      ),
    );
  }
}

class _EligibleChildSummary extends StatelessWidget {
  const _EligibleChildSummary({
    required this.child,
    required this.preview,
    this.sessionDate,
  });

  final EligibleChild child;
  final bool preview;
  final DateTime? sessionDate;

  bool _isTodayUtc(DateTime? date) {
    if (date == null) return false;
    final utcDate = toUtcMidnight(date);
    final todayUtc = toUtcMidnight(DateTime.now());
    return utcDate.year == todayUtc.year &&
        utcDate.month == todayUtc.month &&
        utcDate.day == todayUtc.day;
  }

  String _guardianSummary(BuildContext context) {
    final l10n = context.l10n;
    final name = child.guardianName ?? '-';
    final rel = child.guardianRelationship != null
        ? ' (${localizeGuardianRelationship(child.guardianRelationship!, l10n)})'
        : '';
    final phone = child.guardianPhone != null
        ? ' • ${child.guardianPhone}'
        : '';
    return '$name$rel$phone';
  }

  List<DoseTimelineItem> _buildDoseItems(BuildContext context) {
    final l10n = context.l10n;
    return [
      for (final dose in child.suggestedDoses)
        DoseTimelineItem(
          title: dose.vaccineName,
          subtitle: dose.administeredOnScheduleDate
              ? l10n.scheduleDoseDone
              : dose.isOverdue
              ? l10n.immunizationStatusOverdue
              : _isTodayUtc(dose.dueDate ?? sessionDate)
              ? l10n.scheduleDoseDueToday
              : dose.dueDate != null
              ? formatUtcDate(dose.dueDate!, l10n: l10n)
              : l10n.immunizationStatusDueOnDate,
          tone: dose.administeredOnScheduleDate
              ? DoseTimelineTone.administered
              : dose.isOverdue
              ? DoseTimelineTone.overdue
              : DoseTimelineTone.due,
          tooltipMessage: [
            if (dose.dueDate != null)
              l10n.scheduleDoseDueTooltip(
                formatUtcDate(dose.dueDate!, l10n: l10n),
              ),
            if (dose.administeredDate != null)
              l10n.scheduleDoseAdministeredTooltip(
                formatUtcDate(dose.administeredDate!, l10n: l10n),
              ),
          ].join('\n'),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final heading = context.theme.typography.body.sm.copyWith(
      fontWeight: FontWeight.w700,
    );
    final status = StatusBadge.fromStatus(
      child.serviceStatus.label,
      compact: true,
    );
    final divider = FDivider(
      style: .delta(
        color: tokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );
    final hasGuardianInfo =
        child.guardianName != null ||
        child.guardianPhone != null ||
        child.guardianRelationship != null;

    final age = ChildSummaryField(
      l10n.growthTableColAge,
      child.dateOfBirth != null
          ? formatChildAge(child.dateOfBirth!, l10n: l10n)
          : '-',
      numeric: true,
    );
    final sex = ChildSummaryField(
      l10n.childrenColSex,
      localizeGender(child.gender, l10n),
    );
    final doseItems = _buildDoseItems(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: preview ? 12 : 20,
      children: [
        ChildCardHeader(
          id: child.canonicalChildId,
          name: child.name,
          recordLabel: child.medicalRecordId ?? '',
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
              hasGuardianInfo ? _guardianSummary(context) : '—',
            ),
          ),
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
                  child.dateOfBirth != null
                      ? formatUtcDate(child.dateOfBirth!, l10n: l10n)
                      : '-',
                  numeric: true,
                ),
                ChildSummaryField(
                  l10n.scheduleEligibleColChildNameId,
                  child.medicalRecordId ?? '—',
                  numeric: true,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.homeGuardianParent, style: heading),
              if (!hasGuardianInfo)
                Text(l10n.guardiansEmpty)
              else
                OverdueGuardianRow(
                  guardian: OverdueGuardian(
                    id: child.canonicalChildId,
                    name: child.guardianName ?? '-',
                    phone: child.guardianPhone,
                    relationship: child.guardianRelationship,
                  ),
                  copyButtonKey: Key('copy_phone_${child.canonicalChildId}'),
                ),
            ],
          ),
        ],
        if (doseItems.isNotEmpty) ...[
          if (preview) divider,
          DoseTimeline(
            heading: l10n.scheduleEligibleColSuggestedDoses,
            items: doseItems,
            preview: preview,
          ),
        ],
      ],
    );
  }
}
