import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../shared/widgets/app_filter_chip.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/schedules_providers.dart';

String _localizedGender(String? raw, AppLocalizations l10n) {
  if (raw == null || raw.trim().isEmpty) return '-';
  final normalized = raw.trim().toUpperCase();
  if (normalized == 'MALE' || normalized == 'M') {
    return ChildSex.male.localizedLabel(l10n);
  }
  if (normalized == 'FEMALE' || normalized == 'F') {
    return ChildSex.female.localizedLabel(l10n);
  }
  return raw;
}

String _localizedFilterLabel(
  EligibleChildrenRosterStatusFilter filter,
  AppLocalizations l10n,
) {
  return switch (filter) {
    EligibleChildrenRosterStatusFilter.all => l10n.scheduleStatusAll,
    EligibleChildrenRosterStatusFilter.pending =>
      l10n.eligibleChildStatusPending,
    EligibleChildrenRosterStatusFilter.partial =>
      l10n.eligibleChildStatusPartial,
    EligibleChildrenRosterStatusFilter.served => l10n.eligibleChildStatusServed,
  };
}

/// Eligible children roster section with client-side filter chips, search, and responsive layout.
class EligibleChildrenSection extends StatelessWidget {
  const EligibleChildrenSection({
    super.key,
    required this.totalChildrenInSchedule,
    required this.filteredChildren,
    required this.currentFilter,
    required this.searchController,
    required this.onFilterChanged,
    required this.onChildTap,
  });

  final int totalChildrenInSchedule;
  final List<EligibleChild> filteredChildren;
  final EligibleChildrenRosterStatusFilter currentFilter;
  final TextEditingController searchController;
  final ValueChanged<EligibleChildrenRosterStatusFilter> onFilterChanged;
  final ValueChanged<EligibleChild> onChildTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.scheduleEligibleChildrenTitle,
          style: AppTheme.displayTextStyle(context, fontSize: 17),
        ),
        const SizedBox(height: 8),

        // Filter chips and search bar
        Row(
          children: [
            Expanded(
              child: FTextField(
                control: FTextFieldControl.managed(
                  controller: searchController,
                ),
                hint: l10n.scheduleEligibleSearchHint,
                prefixBuilder: (context, style, states) => const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: Icon(FLucideIcons.search, size: 20),
                ),
                suffixBuilder: (context, style, states) =>
                    searchController.text.isNotEmpty
                    ? FButton.icon(
                        variant: FButtonVariant.ghost,
                        onPress: () => searchController.clear(),
                        child: const Icon(FLucideIcons.x, size: 18),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Status Filter Chips
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: EligibleChildrenRosterStatusFilter.values.map((f) {
            final isSelected = currentFilter == f;
            return AppFilterChip(
              label: _localizedFilterLabel(f, l10n),
              selected: isSelected,
              onSelected: (_) => onFilterChanged(f),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        // Empty states or Roster
        if (totalChildrenInSchedule == 0)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            child: Text(
              l10n.scheduleEligibleEmpty,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          )
        else if (filteredChildren.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            child: Text(
              l10n.scheduleEligibleEmptyFiltered,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          )
        else if (context.isExpandedUp)
          _EligibleChildrenTable(
            children: filteredChildren,
            onChildTap: onChildTap,
          )
        else
          Column(
            children: filteredChildren.map((child) {
              return _EligibleChildCard(
                child: child,
                onTap: () => onChildTap(child),
              );
            }).toList(),
          ),
      ],
    );
  }
}

/// Structured table view for eligible children on desktop / wide screens (>= 840px).
class _EligibleChildrenTable extends StatelessWidget {
  const _EligibleChildrenTable({
    required this.children,
    required this.onChildTap,
  });

  final List<EligibleChild> children;
  final ValueChanged<EligibleChild> onChildTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          // Table Header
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
          // Table Rows
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: children.length,
            separatorBuilder: (_, _) => const FDivider(),
            itemBuilder: (context, index) {
              final child = children[index];
              return FTappable(
                onPress: () => onChildTap(child),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      // Child Name & ID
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
                      // Age / Sex / DOB
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${child.dateOfBirth != null ? formatChildAge(child.dateOfBirth!, l10n: l10n) : '-'} • ${_localizedGender(child.gender, l10n)}',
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
                      // Guardian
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
                      // Status
                      Expanded(
                        flex: 2,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: StatusBadge.fromStatus(
                            child.serviceStatus.label,
                            compact: true,
                          ),
                        ),
                      ),
                      // Suggested Doses
                      Expanded(
                        flex: 4,
                        child: Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: child.suggestedDoses.map((dose) {
                            return _SuggestedDoseBadge(dose: dose);
                          }).toList(),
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

/// Compact screen card view for an eligible child (< 840px).
class _EligibleChildCard extends StatelessWidget {
  const _EligibleChildCard({required this.child, required this.onTap});

  final EligibleChild child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    final hasGuardianInfo =
        child.guardianName != null ||
        child.guardianPhone != null ||
        child.guardianRelationship != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppSurfaceCard(
        onTap: onTap,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(
                  name: child.name,
                  seed: child.medicalRecordId ?? child.canonicalChildId,
                  size: 36,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        style: AppTheme.displayTextStyle(context, fontSize: 15),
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
                StatusBadge.fromStatus(child.serviceStatus.label),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.scheduleEligibleCompactMeta(
                child.dateOfBirth != null
                    ? formatChildAge(child.dateOfBirth!, l10n: l10n)
                    : '-',
                child.dateOfBirth != null
                    ? formatUtcDate(child.dateOfBirth!, l10n: l10n)
                    : '-',
                _localizedGender(child.gender, l10n),
              ),
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                color: tokens.ink,
              ),
            ),
            if (hasGuardianInfo) ...[
              const SizedBox(height: 2),
              Text(
                l10n.scheduleEligibleGuardianPrefix(
                  '${child.guardianName ?? '-'}${child.guardianRelationship != null ? ' (${localizeGuardianRelationship(child.guardianRelationship!, l10n)})' : ''}${child.guardianPhone != null ? ' • ${child.guardianPhone}' : ''}',
                ),
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
              ),
            ],
            if (child.suggestedDoses.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: child.suggestedDoses.map((dose) {
                  return _SuggestedDoseBadge(dose: dose);
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Suggested dose badge with urgency, administration indicators, and UTC date tooltip.
class _SuggestedDoseBadge extends StatelessWidget {
  const _SuggestedDoseBadge({required this.dose});

  final SuggestedDose dose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final statusKey = dose.administeredOnScheduleDate
        ? 'administered'
        : (dose.isOverdue ? 'overdue' : 'due_on_date');
    final baseBadge = StatusBadge.fromStatus(statusKey, compact: true);
    final urgencyLabel = dose.administeredOnScheduleDate
        ? l10n.scheduleDoseDone
        : (dose.isOverdue
              ? l10n.immunizationStatusOverdue
              : l10n.scheduleDoseDueToday);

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
