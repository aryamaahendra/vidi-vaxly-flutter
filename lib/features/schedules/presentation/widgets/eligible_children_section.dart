import 'package:flutter/material.dart';

import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/schedules_providers.dart';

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
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Eligible Children Roster',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),

        // Filter chips and search bar
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: searchController,
                decoration: InputDecoration(
                  hintText: 'Search child name or Medical Record ID...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => searchController.clear(),
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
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
            return FilterChip(
              label: Text(f.label),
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
              'No eligible children rostered for this Posyandu Schedule.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else if (filteredChildren.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            child: Text(
              'No children match the active search or status filter.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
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
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Child Name & ID',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Age / Sex',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Guardian',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Status',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Suggested Doses',
                    style: theme.textTheme.titleSmall?.copyWith(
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
            separatorBuilder: (_, _) =>
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
            itemBuilder: (context, index) {
              final child = children[index];
              return InkWell(
                onTap: () => onChildTap(child),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              child.name,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (child.medicalRecordId != null)
                              Text(
                                child.medicalRecordId!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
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
                              '${child.formattedAge} • ${child.gender ?? "-"}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'DOB: ${child.formattedDateOfBirth}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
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
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (child.guardianPhone != null ||
                                child.guardianRelationship != null)
                              Text(
                                [
                                  if (child.guardianRelationship != null)
                                    child.guardianRelationship,
                                  if (child.guardianPhone != null)
                                    child.guardianPhone,
                                ].join(' • '),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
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
    final theme = Theme.of(context);

    final hasGuardianInfo =
        child.guardianName != null ||
        child.guardianPhone != null ||
        child.guardianRelationship != null;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          child.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (child.medicalRecordId != null)
                          Text(
                            child.medicalRecordId!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  StatusBadge.fromStatus(child.serviceStatus.label),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Age: ${child.formattedAge} (DOB: ${child.formattedDateOfBirth}) • Sex: ${child.gender ?? "-"}',
                style: theme.textTheme.bodySmall,
              ),
              if (hasGuardianInfo) ...[
                const SizedBox(height: 2),
                Text(
                  'Guardian: ${child.guardianName ?? '-'}${child.guardianRelationship != null ? ' (${child.guardianRelationship})' : ''}${child.guardianPhone != null ? ' • ${child.guardianPhone}' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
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
    final statusKey = dose.administeredOnScheduleDate
        ? 'administered'
        : (dose.isOverdue ? 'overdue' : 'due_on_date');
    final baseBadge = StatusBadge.fromStatus(statusKey, compact: true);
    final urgencyLabel = dose.administeredOnScheduleDate
        ? 'Done'
        : (dose.isOverdue ? 'Overdue' : 'Due Today');

    final badge = StatusBadge(
      label: '${dose.vaccineName} • $urgencyLabel',
      icon: baseBadge.icon,
      type: baseBadge.type,
      compact: true,
    );

    final tooltipParts = <String>[
      if (dose.formattedDueDate != null) 'Due: ${dose.formattedDueDate}',
      if (dose.formattedAdministeredDate != null)
        'Administered: ${dose.formattedAdministeredDate}',
    ];

    if (tooltipParts.isNotEmpty) {
      return Tooltip(message: tooltipParts.join('\n'), child: badge);
    }
    return badge;
  }
}
