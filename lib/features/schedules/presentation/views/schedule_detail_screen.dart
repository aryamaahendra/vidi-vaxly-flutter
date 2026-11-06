import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../providers/schedules_providers.dart';

/// Read-only Posyandu Schedule Detail screen (`/schedules/:id`).
class ScheduleDetailScreen extends ConsumerStatefulWidget {
  const ScheduleDetailScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  ConsumerState<ScheduleDetailScreen> createState() =>
      _ScheduleDetailScreenState();
}

class _ScheduleDetailScreenState extends ConsumerState<ScheduleDetailScreen> {
  EligibleChildrenRosterStatusFilter _statusFilter =
      EligibleChildrenRosterStatusFilter.all;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final detailAsync = ref.watch(scheduleDetailProvider(widget.scheduleId));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/schedules');
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Posyandu Schedule Detail'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back to Schedules',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/schedules');
              }
            },
          ),
        ),
        body: ContentConstraint(
          maxWidth: 1200,
          padding: EdgeInsets.zero,
          child: detailAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) {
              final message = error is AppException
                  ? error.message
                  : 'Failed to load Posyandu Schedule';
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                        onPressed: () => ref.invalidate(
                          scheduleDetailProvider(widget.scheduleId),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            data: (detail) {
              final filteredChildren = filterEligibleChildren(
                children: detail.eligibleChildren,
                statusFilter: _statusFilter,
                searchQuery: _searchController.text,
              );

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Staff conflict warning banner (conditional)
                    if (detail.hasStaffConflicts) ...[
                      _StaffConflictsBanner(
                        conflicts: detail.staffConflicts,
                        onConflictTap: (conflictScheduleId) {
                          context.push('/schedules/$conflictScheduleId');
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Session logistics header card
                    _ScheduleHeaderCard(detail: detail),
                    const SizedBox(height: 16),

                    // Vaccine Preparation Summary
                    _VaccineSummarySection(summary: detail.vaccineSummary),
                    const SizedBox(height: 16),

                    // Eligible Children Roster
                    _EligibleChildrenSection(
                      totalChildrenInSchedule: detail.eligibleChildren.length,
                      filteredChildren: filteredChildren,
                      currentFilter: _statusFilter,
                      searchController: _searchController,
                      onFilterChanged: (filter) {
                        setState(() => _statusFilter = filter);
                      },
                      onChildTap: (child) {
                        context.push('/children/${child.canonicalChildId}');
                      },
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Conditional warning callout when staff members are double booked.
class _StaffConflictsBanner extends StatelessWidget {
  const _StaffConflictsBanner({
    required this.conflicts,
    required this.onConflictTap,
  });

  final List<ScheduleStaffConflict> conflicts;
  final ValueChanged<String> onConflictTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final warningColor = theme.colorScheme.error;

    return Container(
      key: const Key('staff_conflicts_banner'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.errorContainer.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warningColor.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: warningColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Staff Scheduling Conflict Detected',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...conflicts.map((conflict) {
            return InkWell(
              onTap: () => onConflictTap(conflict.conflictingScheduleId),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${conflict.staffName} is also assigned to ${conflict.conflictingFacilityName} (${conflict.formattedConflictTime})',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Header card displaying facility, date, status, notes, assigned staff, and progress metrics.
class _ScheduleHeaderCard extends StatelessWidget {
  const _ScheduleHeaderCard({required this.detail});

  final PosyanduScheduleDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Facility name & status badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        detail.facilityName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (detail.facilityCode != null ||
                          detail.wilayahName != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (detail.facilityCode != null)
                              detail.facilityCode,
                            if (detail.wilayahName != null) detail.wilayahName,
                          ].join(' • '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (detail.facilityAddress != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          detail.facilityAddress!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                StatusBadge.fromStatus(detail.status.name),
              ],
            ),
            const Divider(height: 24),

            // Date & Time
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      detail.formattedDate,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      detail.formattedTime,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // Assigned Staff
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.people_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Staff: ${detail.assignedStaffNames}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),

            // Notes if present
            if (detail.notes != null && detail.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  detail.notes!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],

            const Divider(height: 24),

            // Attendance Progress & Suggested Doses
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _ProgressMetric(
                  label: 'Children Served',
                  value:
                      '${detail.servedChildrenCount} / ${detail.eligibleChildrenCount}',
                  icon: Icons.how_to_reg_rounded,
                ),
                _ProgressMetric(
                  label: 'Total Doses',
                  value: '${detail.totalSuggestedDoses}',
                  icon: Icons.vaccines_rounded,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 6),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// Cold-chain preparation summary per vaccine.
class _VaccineSummarySection extends StatelessWidget {
  const _VaccineSummarySection({required this.summary});

  final List<ScheduleVaccineSummary> summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.medical_services_outlined,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Cold-Chain Vaccine Preparation',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (summary.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No vaccine dose preparation required for this session.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              ...summary.map((vac) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        vac.vaccineName,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Suggested: ${vac.totalSuggestedDoses}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        'Pending: ${vac.pendingDoses}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Done: ${vac.administeredDoses}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

/// Eligible children roster section with client-side filter chips, search, and responsive layout.
class _EligibleChildrenSection extends StatelessWidget {
  const _EligibleChildrenSection({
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

/// Compact screen card view for an eligible child (< 840px).
class _EligibleChildCard extends StatelessWidget {
  const _EligibleChildCard({required this.child, required this.onTap});

  final EligibleChild child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              if (child.guardianName != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Guardian: ${child.guardianName}${child.guardianRelationship != null ? ' (${child.guardianRelationship})' : ''}${child.guardianPhone != null ? ' • ${child.guardianPhone}' : ''}',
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

/// Reusable suggested dose badge with urgency and administration indicators.
class _SuggestedDoseBadge extends StatelessWidget {
  const _SuggestedDoseBadge({required this.dose});

  final SuggestedDose dose;

  @override
  Widget build(BuildContext context) {
    final StatusBadgeType badgeType;
    final IconData icon;

    if (dose.administeredOnScheduleDate) {
      badgeType = StatusBadgeType.administered;
      icon = Icons.check_circle_rounded;
    } else if (dose.isOverdue) {
      badgeType = StatusBadgeType.overdue;
      icon = Icons.error_rounded;
    } else {
      badgeType = StatusBadgeType.dueSoon;
      icon = Icons.schedule_rounded;
    }

    return StatusBadge(
      label: dose.vaccineName,
      icon: icon,
      type: badgeType,
      compact: true,
    );
  }
}
