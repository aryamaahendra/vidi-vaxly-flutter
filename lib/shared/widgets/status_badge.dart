import 'package:flutter/material.dart';

import '../../app/theme.dart';
export '../../app/theme.dart' show ClinicalStatusColors;

/// Helper extension to easily access [ClinicalStatusColors] from [BuildContext].
extension ClinicalStatusColorsExtension on BuildContext {
  ClinicalStatusColors get clinicalColors {
    final theme = Theme.of(this);
    return theme.extension<ClinicalStatusColors>() ??
        (theme.brightness == Brightness.dark
            ? ClinicalStatusColors.dark
            : ClinicalStatusColors.light);
  }
}

/// Semantic clinical status types supported by [StatusBadge].
enum StatusBadgeType {
  // Immunization & Dose statuses
  upToDate,
  completeForAge,
  overdue,
  dueSoon,
  notYetDue,
  administered,
  administeredOffSchedule,

  // Visit commit statuses
  committed,
  uncommitted,
  draft,

  // User / Account roles & statuses
  staff,
  admin,
  guardian,
  active,
  inactive,
  suspended,
  info,

  // Posyandu Schedule lifecycle
  scheduleToday,
  scheduleUpcoming,
  scheduleCompleted,
}

/// A shared, accessible status chip/badge styled with clinical semantic colors.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.type,
    this.icon,
    this.compact = false,
  });

  /// Factory constructors for convenient domain status mappings
  factory StatusBadge.fromStatus(String status, {bool compact = false}) {
    final normalized = status.trim().toLowerCase();
    return switch (normalized) {
      'up_to_date' || 'uptodate' => StatusBadge(
        label: 'Up to Date',
        type: StatusBadgeType.upToDate,
        icon: Icons.check_circle_rounded,
        compact: compact,
      ),
      'complete_for_age' || 'complete' => StatusBadge(
        label: 'Complete for Age',
        type: StatusBadgeType.completeForAge,
        icon: Icons.verified_rounded,
        compact: compact,
      ),
      'overdue' => StatusBadge(
        label: 'Overdue',
        type: StatusBadgeType.overdue,
        icon: Icons.error_rounded,
        compact: compact,
      ),
      'due_soon' || 'due' => StatusBadge(
        label: 'Due Soon',
        type: StatusBadgeType.dueSoon,
        icon: Icons.schedule_rounded,
        compact: compact,
      ),
      'not_yet_due' => StatusBadge(
        label: 'Not Yet Due',
        type: StatusBadgeType.notYetDue,
        icon: Icons.hourglass_empty_rounded,
        compact: compact,
      ),
      'administered' => StatusBadge(
        label: 'Administered',
        type: StatusBadgeType.administered,
        icon: Icons.done_all_rounded,
        compact: compact,
      ),
      'administered_off_schedule' => StatusBadge(
        label: 'Off Schedule',
        type: StatusBadgeType.administeredOffSchedule,
        icon: Icons.published_with_changes_rounded,
        compact: compact,
      ),
      'committed' => StatusBadge(
        label: 'COMMITTED',
        type: StatusBadgeType.committed,
        icon: Icons.lock_rounded,
        compact: compact,
      ),
      'uncommitted' => StatusBadge(
        label: 'UNCOMMITTED',
        type: StatusBadgeType.uncommitted,
        icon: Icons.edit_note_rounded,
        compact: compact,
      ),
      'draft' => StatusBadge(
        label: 'DRAFT',
        type: StatusBadgeType.draft,
        icon: Icons.edit_note_rounded,
        compact: compact,
      ),
      'staff' => StatusBadge(
        label: 'STAFF',
        type: StatusBadgeType.staff,
        icon: Icons.badge_rounded,
        compact: compact,
      ),
      'admin' => StatusBadge(
        label: 'ADMIN',
        type: StatusBadgeType.admin,
        icon: Icons.admin_panel_settings_rounded,
        compact: compact,
      ),
      'active' => StatusBadge(
        label: 'Active',
        type: StatusBadgeType.active,
        icon: Icons.check_rounded,
        compact: compact,
      ),
      'inactive' => StatusBadge(
        label: 'Inactive',
        type: StatusBadgeType.inactive,
        icon: Icons.pause_circle_rounded,
        compact: compact,
      ),
      'suspended' => StatusBadge(
        label: 'Suspended',
        type: StatusBadgeType.suspended,
        icon: Icons.block_rounded,
        compact: compact,
      ),
      'today' => StatusBadge(
        label: 'Today',
        type: StatusBadgeType.scheduleToday,
        icon: Icons.event_available_rounded,
        compact: compact,
      ),
      'upcoming' => StatusBadge(
        label: 'Upcoming',
        type: StatusBadgeType.scheduleUpcoming,
        icon: Icons.event_note_rounded,
        compact: compact,
      ),
      'completed' => StatusBadge(
        label: 'Completed',
        type: StatusBadgeType.scheduleCompleted,
        icon: Icons.task_alt_rounded,
        compact: compact,
      ),
      'pending' => StatusBadge(
        label: 'Pending',
        type: StatusBadgeType.dueSoon,
        icon: Icons.hourglass_top_rounded,
        compact: compact,
      ),
      'partial' => StatusBadge(
        label: 'Partial',
        type: StatusBadgeType.uncommitted,
        icon: Icons.published_with_changes_rounded,
        compact: compact,
      ),
      'served' => StatusBadge(
        label: 'Served',
        type: StatusBadgeType.completeForAge,
        icon: Icons.check_circle_outline_rounded,
        compact: compact,
      ),
      'due_on_date' => StatusBadge(
        label: 'Due On Date',
        type: StatusBadgeType.dueSoon,
        icon: Icons.event_rounded,
        compact: compact,
      ),
      _ => StatusBadge(
        label: status,
        type: StatusBadgeType.info,
        compact: compact,
      ),
    };
  }

  final String label;
  final StatusBadgeType type;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final clinicalColors =
        theme.extension<ClinicalStatusColors>() ??
        (theme.brightness == Brightness.dark
            ? ClinicalStatusColors.dark
            : ClinicalStatusColors.light);

    final (background, foreground, border) = switch (type) {
      StatusBadgeType.upToDate ||
      StatusBadgeType.completeForAge ||
      StatusBadgeType.administered ||
      StatusBadgeType.active ||
      StatusBadgeType.scheduleCompleted => (
        clinicalColors.upToDateContainer,
        clinicalColors.onUpToDateContainer,
        clinicalColors.upToDate.withValues(alpha: 0.3),
      ),

      StatusBadgeType.overdue || StatusBadgeType.suspended => (
        clinicalColors.overdueContainer,
        clinicalColors.onOverdueContainer,
        clinicalColors.overdue.withValues(alpha: 0.3),
      ),

      StatusBadgeType.dueSoon ||
      StatusBadgeType.administeredOffSchedule ||
      StatusBadgeType.scheduleToday => (
        clinicalColors.dueSoonContainer,
        clinicalColors.onDueSoonContainer,
        clinicalColors.dueSoon.withValues(alpha: 0.3),
      ),

      StatusBadgeType.uncommitted ||
      StatusBadgeType.notYetDue ||
      StatusBadgeType.draft ||
      StatusBadgeType.inactive ||
      StatusBadgeType.scheduleUpcoming => (
        clinicalColors.draftContainer,
        clinicalColors.onDraftContainer,
        clinicalColors.draft.withValues(alpha: 0.3),
      ),

      StatusBadgeType.committed ||
      StatusBadgeType.staff ||
      StatusBadgeType.admin ||
      StatusBadgeType.guardian ||
      StatusBadgeType.info => (
        clinicalColors.committedContainer,
        clinicalColors.onCommittedContainer,
        clinicalColors.committed.withValues(alpha: 0.3),
      ),
    };

    final content = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: compact ? 12 : 14, color: foreground),
          SizedBox(width: compact ? 4 : 6),
        ],
        Text(
          label,
          style: (theme.textTheme.labelSmall ?? const TextStyle()).copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 6 : 10,
          vertical: compact ? 2 : 4,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(tokens.badgeRadius),
          border: Border.all(
            color: tokens.isSoft ? border : tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: content,
      ),
    );
  }
}
