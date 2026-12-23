import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/child_providers.dart';
import '../../../../shared/providers/visit_providers.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/child_card_header.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/overdue_guardian_row.dart';
import '../../../../shared/widgets/status_badge.dart';
import 'eligible_child_card.dart';

/// Enriched detail sheet body for an [EligibleChild].
///
/// Watches [childDetailProvider] only while open to fall back to the child's
/// full guardian list when the schedule payload omits guardian fields, and
/// [childGrowthHistoryProvider] to display the latest measurement and date.
class EligibleChildSheetBody extends ConsumerWidget {
  const EligibleChildSheetBody({
    super.key,
    required this.child,
    this.sessionDate,
  });

  final EligibleChild child;
  final DateTime? sessionDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    final hasScheduleGuardian =
        child.guardianName != null ||
        child.guardianPhone != null ||
        child.guardianRelationship != null;

    // Fetch full child detail only while sheet is open for guardian fallback.
    final detailAsync = hasScheduleGuardian
        ? null
        : ref.watch(childDetailProvider(child.canonicalChildId));
    final fallbackGuardian = detailAsync?.asData?.value.guardians.firstOrNull;

    final growthAsync = ref.watch(
      childGrowthHistoryProvider(child.canonicalChildId),
    );
    final latestPoint = growthAsync.asData?.value.lastOrNull;
    final isLoadingMeasurement = growthAsync.isLoading && latestPoint == null;
    final heightValue = isLoadingMeasurement
        ? '…'
        : latestPoint != null
        ? formatLengthCm(latestPoint.measurement.heightCm)
        : '—';
    final weightValue = isLoadingMeasurement
        ? '…'
        : latestPoint != null
        ? formatWeightKg(latestPoint.measurement.weightKg)
        : '—';
    final headCirc = latestPoint?.measurement.headCircumferenceCm;
    final measurementDateValue = latestPoint != null
        ? formatUtcDate(latestPoint.visitDate, l10n: l10n)
        : '—';

    final infoRows = [
      EligibleChildDetailRow(
        icon: RemixIcons.cake_2_line,
        label: l10n.growthTableColAge,
        value: child.dateOfBirth != null
            ? formatChildAge(child.dateOfBirth!, l10n: l10n)
            : '-',
      ),
      EligibleChildDetailRow(
        icon: RemixIcons.calendar_2_line,
        label: l10n.childDemoDateOfBirth,
        value: child.dateOfBirth != null
            ? formatUtcDate(child.dateOfBirth!, l10n: l10n)
            : '-',
      ),
      EligibleChildDetailRow(
        icon: RemixIcons.user_line,
        label: l10n.childrenColSex,
        value: localizeGender(child.gender, l10n),
        numeric: false,
      ),
      if (sessionDate != null)
        EligibleChildDetailRow(
          icon: RemixIcons.calendar_event_line,
          label: l10n.scheduleSessionDate,
          value: formatUtcDate(sessionDate!, l10n: l10n),
        ),
      EligibleChildDetailRow(
        icon: RemixIcons.ruler_line,
        label: l10n.growthTableColHeight,
        value: heightValue,
      ),
      EligibleChildDetailRow(
        icon: RemixIcons.scales_3_line,
        label: l10n.growthTableColWeight,
        value: weightValue,
      ),
      if (headCirc != null)
        EligibleChildDetailRow(
          icon: RemixIcons.compass_3_line,
          label: l10n.growthTableColHeadCirc,
          value: formatLengthCm(headCirc),
        ),
      EligibleChildDetailRow(
        icon: RemixIcons.calendar_check_line,
        label: l10n.homeChildMeasuredOn,
        value: measurementDateValue,
      ),
    ];

    final OverdueGuardian? resolvedGuardian = hasScheduleGuardian
        ? OverdueGuardian(
            id: child.canonicalChildId,
            name: child.guardianName ?? '-',
            phone: child.guardianPhone,
            relationship: child.guardianRelationship,
          )
        : fallbackGuardian != null
        ? OverdueGuardian(
            id: fallbackGuardian.id,
            name: fallbackGuardian.name,
            phone: fallbackGuardian.phone,
            relationship: fallbackGuardian.relationshipType.toWire(),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        ContentConstraint(
          child: ChildCardHeader(
            id: child.canonicalChildId,
            name: child.name,
            recordLabel: child.medicalRecordId ?? '',
            compactIdentity: true,
            status: status,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ContentConstraint(
              child: SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(l10n.homeChildInfo, style: heading),
                ),
              ),
            ),
            for (final (index, row) in infoRows.indexed) ...[
              if (index > 0) divider,
              ContentConstraint(
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: row,
                  ),
                ),
              ),
            ],
          ],
        ),
        ContentConstraint(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.homeGuardianParent, style: heading),
              if (resolvedGuardian == null && detailAsync?.isLoading == true)
                Text(
                  '…',
                  style: context.theme.typography.body.xs.copyWith(
                    color: tokens.inkMuted,
                  ),
                )
              else if (resolvedGuardian == null)
                Text(
                  l10n.guardiansEmpty,
                  style: context.theme.typography.body.xs.copyWith(
                    color: tokens.inkMuted,
                  ),
                )
              else
                OverdueGuardianRow(
                  guardian: resolvedGuardian,
                  copyButtonKey: Key('copy_phone_${child.canonicalChildId}'),
                ),
            ],
          ),
        ),
        if (child.suggestedDoses.isNotEmpty)
          ContentConstraint(
            child: _SheetDoseSection(
              doses: child.suggestedDoses,
              sessionDate: sessionDate,
            ),
          ),
      ],
    );
  }
}

class _SheetDoseSection extends StatelessWidget {
  const _SheetDoseSection({required this.doses, this.sessionDate});

  final List<SuggestedDose> doses;
  final DateTime? sessionDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final body = context.theme.typography.body;
    final refDate = toUtcMidnight(sessionDate ?? DateTime.now());

    final divider = FDivider(
      style: .delta(
        color: tokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(
          '${l10n.scheduleEligibleColSuggestedDoses} (${doses.length})',
          style: body.sm.copyWith(fontWeight: FontWeight.w700),
        ),
        AppSurfaceCard(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, dose) in doses.indexed) ...[
                if (index > 0) divider,
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: _SheetDoseRow(dose: dose, refDate: refDate),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SheetDoseRow extends StatelessWidget {
  const _SheetDoseRow({required this.dose, required this.refDate});

  final SuggestedDose dose;
  final DateTime refDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final body = context.theme.typography.body;
    final timing = resolveEligibleDoseTiming(dose, refDate);
    final dueDate = dose.dueDate != null ? toUtcMidnight(dose.dueDate!) : null;

    final (
      Color bg,
      Color fg,
      String statusLabel,
      IconData icon,
    ) = switch (timing) {
      EligibleDoseTiming.done => (
        tokens.primarySoft,
        tokens.primarySoftText,
        l10n.scheduleDoseDone,
        RemixIcons.check_line,
      ),
      EligibleDoseTiming.onDate => (
        tokens.primarySoft,
        tokens.primarySoftText,
        l10n.immunizationStatusDueOnDate,
        RemixIcons.syringe_line,
      ),
      EligibleDoseTiming.overdue => (
        tokens.coralSoft,
        tokens.crimson,
        l10n.immunizationStatusOverdue,
        RemixIcons.syringe_line,
      ),
      EligibleDoseTiming.early => (
        tokens.ochreSoft,
        tokens.warnText,
        l10n.scheduleDoseEarly,
        RemixIcons.syringe_line,
      ),
    };

    String? deltaLabel;
    if (dueDate != null && timing != EligibleDoseTiming.done) {
      final diffDays = dueDate.difference(refDate).inDays;
      if (diffDays == 0) {
        deltaLabel = l10n.scheduleDoseDueToday;
      } else if (diffDays < 0) {
        deltaLabel = l10n.overdueDaysDuration(diffDays.abs());
      } else {
        deltaLabel = l10n.scheduleDoseDaysAhead(diffDays);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(icon, size: 16, color: fg),
                Flexible(
                  child: Text(
                    dose.vaccineName,
                    style: body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ),
              ],
            ),
            FBadge(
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
                padding: .value(
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
              child: Text(
                statusLabel,
                style: body.xs3.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (dose.dueDate != null)
          Text(
            deltaLabel != null
                ? '${l10n.scheduleDoseDueTooltip(formatUtcDate(dose.dueDate!, l10n: l10n))} ($deltaLabel)'
                : l10n.scheduleDoseDueTooltip(
                    formatUtcDate(dose.dueDate!, l10n: l10n),
                  ),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: body.xs.fontSize,
              color: timing == EligibleDoseTiming.overdue
                  ? fg
                  : tokens.inkMuted,
            ),
          ),
        if (dose.administeredDate != null)
          Text(
            l10n.scheduleDoseAdministeredTooltip(
              formatUtcDate(dose.administeredDate!, l10n: l10n),
            ),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: body.xs.fontSize,
              color: tokens.primarySoftText,
            ),
          ),
      ],
    );
  }
}
