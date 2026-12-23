import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';
import 'eligible_child_card.dart';

/// Wide-screen table view for eligible children (>= 780px & normal text scale).
/// Tapping any row opens [showEligibleChildSheet].
class EligibleChildrenTable extends StatelessWidget {
  const EligibleChildrenTable({
    super.key,
    required this.children,
    required this.onChildDetail,
    required this.onRecordVisit,
    this.sessionDate,
  });

  final List<EligibleChild> children;
  final ValueChanged<EligibleChild> onChildDetail;
  final ValueChanged<EligibleChild> onRecordVisit;
  final DateTime? sessionDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final hairline = FDivider(
      style: .delta(
        color: tokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.paperAlt,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(tokens.cardRadius),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    l10n.scheduleEligibleColChildNameId,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.overdueColAgeSex,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    l10n.roleGuardian,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    l10n.schedulesColStatus,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    l10n.scheduleEligibleColSuggestedDoses,
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: children.length,
            separatorBuilder: (_, _) => hairline,
            itemBuilder: (context, index) {
              final child = children[index];
              return FTappable(
                onPress: () => showEligibleChildSheet(
                  context: context,
                  child: child,
                  sessionDate: sessionDate,
                  onDetail: () => onChildDetail(child),
                  onRecordVisit: () => onRecordVisit(child),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Row(
                          children: [
                            InitialsAvatar(
                              name: child.name,
                              seed:
                                  child.medicalRecordId ??
                                  child.canonicalChildId,
                              size: 32,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    child.name,
                                    style: typography.body.sm.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (child.medicalRecordId != null)
                                    Text(
                                      child.medicalRecordId!,
                                      style: AppTheme.monoTextStyle(
                                        context,
                                        fontSize: 11,
                                        color: tokens.inkMuted,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${child.dateOfBirth != null ? formatChildAge(child.dateOfBirth!, l10n: l10n) : '-'} • ${localizeGender(child.gender, l10n)}',
                              style: typography.body.xs.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              l10n.scheduleEligibleDob(
                                child.dateOfBirth != null
                                    ? formatUtcDate(
                                        child.dateOfBirth!,
                                        l10n: l10n,
                                      )
                                    : '-',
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
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              child.guardianName ?? '-',
                              style: typography.body.xs.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (child.guardianPhone != null ||
                                child.guardianRelationship != null)
                              Text(
                                [
                                  if (child.guardianRelationship != null)
                                    localizeGuardianRelationship(
                                      child.guardianRelationship!,
                                      l10n,
                                    ),
                                  if (child.guardianPhone != null)
                                    child.guardianPhone,
                                ].join(' • '),
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: 11,
                                  color: tokens.inkMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: StatusBadge.fromStatus(
                            child.serviceStatus.label,
                            compact: true,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 4,
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            for (final dose in child.suggestedDoses)
                              _TableDoseBadge(
                                dose: dose,
                                sessionDate: sessionDate,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TableDoseBadge extends StatelessWidget {
  const _TableDoseBadge({required this.dose, this.sessionDate});

  final SuggestedDose dose;
  final DateTime? sessionDate;

  bool _isTodayUtc(DateTime? date) {
    if (date == null) return false;
    final utcDate = toUtcMidnight(date);
    final todayUtc = toUtcMidnight(DateTime.now());
    return utcDate.year == todayUtc.year &&
        utcDate.month == todayUtc.month &&
        utcDate.day == todayUtc.day;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final statusKey = dose.administeredOnScheduleDate
        ? 'administered'
        : (dose.isOverdue ? 'overdue' : 'due_on_date');
    final baseBadge = StatusBadge.fromStatus(statusKey, compact: true);
    final urgencyLabel = dose.administeredOnScheduleDate
        ? l10n.scheduleDoseDone
        : dose.isOverdue
        ? l10n.immunizationStatusOverdue
        : _isTodayUtc(dose.dueDate ?? sessionDate)
        ? l10n.scheduleDoseDueToday
        : dose.dueDate != null
        ? formatUtcDate(dose.dueDate!, l10n: l10n)
        : l10n.immunizationStatusDueOnDate;

    final badge = StatusBadge(
      label: '${dose.vaccineName} • $urgencyLabel',
      icon: baseBadge.icon,
      type: baseBadge.type,
      compact: true,
    );

    final tooltipParts = <String>[
      if (dose.dueDate != null)
        l10n.scheduleDoseDueTooltip(formatUtcDate(dose.dueDate!, l10n: l10n)),
      if (dose.administeredDate != null)
        l10n.scheduleDoseAdministeredTooltip(
          formatUtcDate(dose.administeredDate!, l10n: l10n),
        ),
    ];

    if (tooltipParts.isNotEmpty) {
      return FTooltip(
        tipBuilder: (context, controller) => Text(tooltipParts.join('\n')),
        child: badge,
      );
    }
    return badge;
  }
}
