import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/child_card_header.dart';
import '../../../../shared/widgets/child_detail_sheet.dart';
import '../../../../shared/widgets/status_badge.dart';
import 'eligible_child_sheet_body.dart';

/// Timing bucket for a [SuggestedDose] relative to a schedule session date.
enum EligibleDoseTiming { done, onDate, overdue, early }

/// Resolves the semantic timing bucket of [dose] against [sessionDate].
EligibleDoseTiming resolveEligibleDoseTiming(
  SuggestedDose dose,
  DateTime? sessionDate,
) {
  if (dose.administeredOnScheduleDate) return EligibleDoseTiming.done;
  final refDate = toUtcMidnight(sessionDate ?? DateTime.now());
  final dueDate = dose.dueDate != null ? toUtcMidnight(dose.dueDate!) : null;
  if (dose.isOverdue || (dueDate != null && dueDate.isBefore(refDate))) {
    return EligibleDoseTiming.overdue;
  }
  if (dueDate != null && dueDate.isAfter(refDate)) {
    return EligibleDoseTiming.early;
  }
  return EligibleDoseTiming.onDate;
}

String _formatShortDate(DateTime date) {
  final utc = toUtcMidnight(date);
  final day = utc.day.toString().padLeft(2, '0');
  final month = utc.month.toString().padLeft(2, '0');
  final year = (utc.year % 100).toString().padLeft(2, '0');
  return '$day/$month/$year';
}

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
    padBody: false,
    body: EligibleChildSheetBody(child: child, sessionDate: sessionDate),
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

/// Dossier-style card for an eligible child matching `ChildCard.home`.
///
/// Shows status, age with short birth date, sex, guardian, and recommended
/// vaccine dose badges color-coded by timing against [sessionDate].
/// Tapping opens [showEligibleChildSheet] with full details and actions.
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

  String _guardianCompactLabel(BuildContext context) {
    final l10n = context.l10n;
    final name = child.guardianName?.trim();
    final rel = child.guardianRelationship != null
        ? localizeGuardianRelationship(child.guardianRelationship!, l10n)
        : null;
    if (name != null && name.isNotEmpty) {
      return rel != null ? '$name ($rel)' : name;
    }
    return rel ?? '—';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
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
    final dob = child.dateOfBirth;
    final ageValue = dob != null
        ? '${formatChildAge(dob, l10n: l10n)} (${_formatShortDate(dob)})'
        : '-';
    final rows = [
      EligibleChildDetailRow(
        icon: RemixIcons.shield_check_line,
        label: l10n.childrenColStatus,
        value: '',
        badge: status,
      ),
      EligibleChildDetailRow(
        icon: RemixIcons.cake_2_line,
        label: l10n.growthTableColAge,
        value: ageValue,
      ),
      EligibleChildDetailRow(
        icon: RemixIcons.user_line,
        label: l10n.childrenColSex,
        value: localizeGender(child.gender, l10n),
        numeric: false,
      ),
      EligibleChildDetailRow(
        icon: RemixIcons.parent_line,
        label: l10n.roleGuardian,
        value: _guardianCompactLabel(context),
        numeric: false,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('eligible_child_card_${child.canonicalChildId}'),
        padding: EdgeInsets.zero,
        onTap: () => showEligibleChildSheet(
          context: context,
          child: child,
          sessionDate: sessionDate,
          onDetail: onDetail,
          onRecordVisit: onRecordVisit,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: ChildCardHeader(
                id: child.canonicalChildId,
                name: child.name,
                recordLabel: child.medicalRecordId ?? '',
                compactIdentity: true,
              ),
            ),
            for (final row in rows) ...[
              divider,
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: row,
              ),
            ],
            if (child.suggestedDoses.isNotEmpty) ...[
              divider,
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${l10n.scheduleEligibleColSuggestedDoses} (${child.suggestedDoses.length})',
                      style: context.theme.typography.body.sm.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final dose in child.suggestedDoses)
                          _SuggestedDoseBadge(
                            dose: dose,
                            sessionDate: sessionDate,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else
              const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }
}

/// Icon + label + value (or badge) row shared by the card and detail sheet.
class EligibleChildDetailRow extends StatelessWidget {
  const EligibleChildDetailRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.numeric = true,
    this.badge,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool numeric;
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
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [title, data],
    );
  }
}

class _SuggestedDoseBadge extends StatelessWidget {
  const _SuggestedDoseBadge({required this.dose, this.sessionDate});

  final SuggestedDose dose;
  final DateTime? sessionDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final style = context.theme.typography.body.xs;
    final dueDate = dose.dueDate != null ? toUtcMidnight(dose.dueDate!) : null;
    final timing = resolveEligibleDoseTiming(dose, sessionDate);

    // Color by timing vs session date: late = red, early = yellow, on date = green.
    final (Color bg, Color fg) = switch (timing) {
      EligibleDoseTiming.done ||
      EligibleDoseTiming.onDate => (tokens.primarySoft, tokens.primarySoftText),
      EligibleDoseTiming.overdue => (tokens.coralSoft, tokens.crimson),
      EligibleDoseTiming.early => (tokens.ochreSoft, tokens.warnText),
    };

    final shortDate = dueDate != null ? _formatShortDate(dueDate) : null;

    final badge = FBadge(
      style: .delta(
        decoration: .value(
          BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(tokens.badgeRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
        padding: .value(const EdgeInsets.symmetric(horizontal: 8, vertical: 5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(RemixIcons.syringe_line, size: 13, color: fg),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              dose.vaccineName,
              style: style.copyWith(color: fg, fontWeight: FontWeight.w600),
            ),
          ),
          if (shortDate != null)
            Text(
              ' · $shortDate',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: style.fontSize,
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );

    final tooltip = [
      if (dose.dueDate != null)
        l10n.scheduleDoseDueTooltip(formatUtcDate(dose.dueDate!, l10n: l10n)),
      if (dose.administeredDate != null)
        l10n.scheduleDoseAdministeredTooltip(
          formatUtcDate(dose.administeredDate!, l10n: l10n),
        ),
    ].join('\n');

    if (tooltip.isNotEmpty) {
      return FTooltip(
        tipBuilder: (context, controller) => Text(tooltip),
        child: badge,
      );
    }
    return badge;
  }
}
