import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Immunization Schedule card matching web `ChildImmunizationStatusCard`:
/// Header with completion ratio, progress bar, overdue & next-due callouts,
/// and collapsible per-vaccine rows with a full expandable dose timeline.
class ImmunizationStatusCard extends ConsumerWidget {
  const ImmunizationStatusCard({super.key, required this.childId});

  final String childId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final isOnline = ref.watch(connectivityProvider).isEffectivelyOnline;
    final statusAsync = ref.watch(
      immunizationStatusProvider(ImmunizationStatusQuery(childId: childId)),
    );

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      child: statusAsync.when(
        data: (status) {
          final series = status.seriesCompletion;
          final totalSeries = series?.totalSeries ?? 0;
          final completedSeries = series?.completedSeries ?? 0;
          final progress = totalSeries > 0
              ? (completedSeries / totalSeries).clamp(0.0, 1.0)
              : 0.0;
          final percent = (progress * 100).round();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.immunizationScheduleTitle,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: 16,
                              color: tokens.ink,
                            ),
                          ),
                        ),
                        Text(
                          '$completedSeries/$totalSeries ($percent%)',
                          key: const Key('series_completion_text'),
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.tealDeep,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Progress bar
                    Container(
                      key: const Key('series_progress_indicator'),
                      height: 10,
                      decoration: BoxDecoration(
                        color: tokens.paperAlt,
                        borderRadius: BorderRadius.circular(tokens.badgeRadius),
                        border: Border.all(color: tokens.borderColor),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress,
                        child: Container(color: tokens.primary),
                      ),
                    ),

                    if (status.overdueDoses.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        key: const Key('overdue_callout_banner'),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: tokens.coralSoft,
                          borderRadius: BorderRadius.circular(
                            tokens.inputRadius,
                          ),
                          border: Border.all(color: tokens.borderColor),
                        ),
                        child: Text.rich(
                          TextSpan(
                            style: typography.body.xs,
                            children: [
                              TextSpan(
                                text: l10n.immunizationOverduePrefix,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: tokens.crimson,
                                ),
                              ),
                              TextSpan(
                                text: status.overdueDoses
                                    .map(
                                      (d) =>
                                          '${d.vaccineName} #${d.doseNumber} (${formatUtcDate(d.dueDate, l10n: l10n)})',
                                    )
                                    .join(', '),
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: tokens.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    if (status.nextDueDoses.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text.rich(
                        key: const Key('next_due_callout_banner'),
                        TextSpan(
                          style: typography.body.xs,
                          children: [
                            TextSpan(
                              text: l10n.immunizationNextDuePrefix,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              ),
                            ),
                            TextSpan(
                              text: status.nextDueDoses
                                  .map(
                                    (d) =>
                                        '${d.vaccineName} #${d.doseNumber} (${formatUtcDate(d.dueDate, l10n: l10n)})',
                                  )
                                  .join(' · '),
                              style: TextStyle(color: tokens.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(height: 1, color: tokens.divider),
              if (status.vaccines.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.immunizationEmptySchedules,
                    style: typography.body.xs.copyWith(color: tokens.inkMuted),
                  ),
                )
              else
                for (int i = 0; i < status.vaccines.length; i++) ...[
                  if (i > 0) Container(height: 1, color: tokens.divider),
                  _VaccineAccordionRow(vaccine: status.vaccines[i]),
                ],
            ],
          );
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: FCircularProgress(),
          ),
        ),
        error: (err, _) {
          final isOfflineUnavailable =
              !isOnline ||
              (err is AppException &&
                  (err.code == AppErrorCode.networkError ||
                      err.message == 'Available when online'));
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(
                    isOfflineUnavailable
                        ? RemixIcons.wifi_off_line
                        : RemixIcons.error_warning_line,
                    color: isOfflineUnavailable
                        ? tokens.inkMuted
                        : tokens.crimson,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isOfflineUnavailable
                        ? l10n.immunizationOfflineUnavailable
                        : l10n.immunizationLoadError,
                    textAlign: TextAlign.center,
                    style: typography.body.sm.copyWith(
                      color: isOfflineUnavailable
                          ? tokens.inkMuted
                          : tokens.crimson,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FButton(
                    variant: .ghost,
                    onPress: () => ref.invalidate(
                      immunizationStatusProvider(
                        ImmunizationStatusQuery(childId: childId),
                      ),
                    ),
                    child: Text(l10n.commonRetry),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VaccineAccordionRow extends StatefulWidget {
  const _VaccineAccordionRow({required this.vaccine});

  final VaccineStatusResult vaccine;

  @override
  State<_VaccineAccordionRow> createState() => _VaccineAccordionRowState();
}

class _VaccineAccordionRowState extends State<_VaccineAccordionRow> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final vaccine = widget.vaccine;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FTappable(
          key: Key('vaccine_row_${vaccine.vaccineId}'),
          onPress: () => setState(() => _expanded = !_expanded),
          builder: (_, _, child) => child!,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          vaccine.vaccineName,
                          style: typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.immunizationDosesCompleted(
                            vaccine.administeredDoses,
                            vaccine.totalDoses,
                          ),
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 11,
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Dose status indicator squares matching web
                  Wrap(
                    spacing: 5,
                    children: [
                      for (final dose in vaccine.doses)
                        Container(
                          width: 8,
                          height: 8,
                          color: switch (dose.status) {
                            DoseStatus.overdue => tokens.coral,
                            DoseStatus.administered => tokens.tealDeep,
                            DoseStatus.administeredOffSchedule =>
                              tokens.warnBar,
                            DoseStatus.notYetDue => tokens.divider,
                          },
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    _expanded
                        ? RemixIcons.arrow_up_s_line
                        : RemixIcons.arrow_down_s_line,
                    size: 18,
                    color: tokens.inkMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded) ...[
          Container(height: 1, color: tokens.divider),
          Container(
            color: tokens.paperAlt.withValues(alpha: 0.45),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < vaccine.doses.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _DoseTimelineItem(
                    dose: vaccine.doses[i],
                    isLast: i == vaccine.doses.length - 1,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _DoseTimelineItem extends StatelessWidget {
  const _DoseTimelineItem({required this.dose, required this.isLast});

  final DoseStatusResult dose;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
      dose.dueDate.year,
      dose.dueDate.month,
      dose.dueDate.day,
    );
    final diffDays = dueDay.difference(today).inDays;
    final overdueDays = diffDays.abs();

    final (
      Color dotBorder,
      Color dotFill,
      Color badgeBg,
      Color badgeFg,
      String statusLabel,
      String relativeTime,
      Color relativeColor,
    ) = switch (dose.status) {
      DoseStatus.overdue => (
        tokens.crimson,
        tokens.coralSoft,
        tokens.coralSoft,
        tokens.crimson,
        l10n.immunizationStatusOverdue,
        l10n.immunizationDaysLate(overdueDays),
        tokens.crimson,
      ),
      DoseStatus.administered => (
        tokens.tealDeep,
        tokens.primarySoft,
        tokens.primarySoft,
        tokens.tealDeep,
        l10n.immunizationStatusAdministered,
        dose.administeredDate != null
            ? l10n.immunizationGivenOn(
                formatUtcDate(dose.administeredDate!, l10n: l10n),
              )
            : '',
        tokens.tealDeep,
      ),
      DoseStatus.administeredOffSchedule => (
        tokens.tealDeep,
        tokens.primarySoft,
        tokens.ochreSoft,
        tokens.warnText,
        l10n.immunizationStatusOffSchedule,
        dose.administeredDate != null
            ? l10n.immunizationGivenOn(
                formatUtcDate(dose.administeredDate!, l10n: l10n),
              )
            : '',
        tokens.warnText,
      ),
      DoseStatus.notYetDue => (
        tokens.divider,
        tokens.paperAlt,
        tokens.paperAlt,
        tokens.inkMuted,
        l10n.immunizationStatusNotYetDue,
        diffDays > 0
            ? l10n.immunizationDaysLeft(diffDays)
            : l10n.immunizationAlreadyDue,
        tokens.inkMuted,
      ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Vertical timeline track + square node matching web
        SizedBox(
          width: 14,
          child: Column(
            children: [
              const SizedBox(height: 4),
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: dotFill,
                  border: Border.all(color: dotBorder, width: 1.5),
                ),
              ),
              if (!isLast)
                Container(
                  width: 1,
                  height: 54,
                  margin: const EdgeInsets.only(top: 4),
                  color: tokens.divider,
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.immunizationDoseLabel(dose.doseNumber),
                      style: typography.body.xs.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(tokens.badgeRadius),
                    ),
                    child: Text(
                      statusLabel,
                      style: typography.body.xs2.copyWith(
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  _DoseMetaField(
                    label: l10n.immunizationRecommendedAgeLabel,
                    value: l10n.immunizationMonthsCount(
                      dose.recommendedAgeMonths,
                    ),
                    isMono: true,
                  ),
                  _DoseMetaField(
                    label: l10n.immunizationExpectedScheduleLabel,
                    value: formatUtcDate(dose.dueDate, l10n: l10n),
                    isMono: true,
                  ),
                  if (dose.administeredDate != null)
                    _DoseMetaField(
                      label: l10n.immunizationAdministeredDateLabel,
                      value: formatUtcDate(dose.administeredDate!, l10n: l10n),
                      isMono: true,
                    ),
                  if (relativeTime.isNotEmpty)
                    _DoseMetaField(
                      label: l10n.immunizationDayStatusLabel,
                      value: relativeTime,
                      valueColor: relativeColor,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DoseMetaField extends StatelessWidget {
  const _DoseMetaField({
    required this.label,
    required this.value,
    this.isMono = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool isMono;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Text.rich(
      TextSpan(
        style: typography.body.xs2.copyWith(color: tokens.inkMuted),
        children: [
          TextSpan(text: '$label '),
          TextSpan(
            text: value,
            style: isMono
                ? AppTheme.monoTextStyle(
                    context,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? tokens.ink,
                  )
                : TextStyle(
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? tokens.ink,
                  ),
          ),
        ],
      ),
    );
  }
}
