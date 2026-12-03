import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
export '../../app/theme.dart' show ClinicalStatusColors;

/// Helper extension to easily access [ClinicalStatusColors] from [BuildContext].
extension ClinicalStatusColorsExtension on BuildContext {
  ClinicalStatusColors get clinicalColors {
    final theme = FTheme.of(this);
    return theme.extensions.whereType<ClinicalStatusColors>().firstOrNull ??
        (theme.colors.brightness == Brightness.dark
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
        icon: FLucideIcons.checkCircle,
        compact: compact,
      ),
      'complete_for_age' || 'complete' => StatusBadge(
        label: 'Complete for Age',
        type: StatusBadgeType.completeForAge,
        icon: FLucideIcons.badgeCheck,
        compact: compact,
      ),
      'overdue' => StatusBadge(
        label: 'Overdue',
        type: StatusBadgeType.overdue,
        icon: FLucideIcons.alertCircle,
        compact: compact,
      ),
      'due_soon' || 'due' => StatusBadge(
        label: 'Due Soon',
        type: StatusBadgeType.dueSoon,
        icon: FLucideIcons.clock,
        compact: compact,
      ),
      'not_yet_due' => StatusBadge(
        label: 'Not Yet Due',
        type: StatusBadgeType.notYetDue,
        icon: FLucideIcons.hourglass,
        compact: compact,
      ),
      'administered' => StatusBadge(
        label: 'Administered',
        type: StatusBadgeType.administered,
        icon: FLucideIcons.checkCheck,
        compact: compact,
      ),
      'administered_off_schedule' => StatusBadge(
        label: 'Off Schedule',
        type: StatusBadgeType.administeredOffSchedule,
        icon: FLucideIcons.refreshCw,
        compact: compact,
      ),
      'committed' => StatusBadge(
        label: 'COMMITTED',
        type: StatusBadgeType.committed,
        icon: FLucideIcons.lock,
        compact: compact,
      ),
      'uncommitted' => StatusBadge(
        label: 'UNCOMMITTED',
        type: StatusBadgeType.uncommitted,
        icon: FLucideIcons.fileEdit,
        compact: compact,
      ),
      'draft' => StatusBadge(
        label: 'DRAFT',
        type: StatusBadgeType.draft,
        icon: FLucideIcons.fileEdit,
        compact: compact,
      ),
      'staff' => StatusBadge(
        label: 'STAFF',
        type: StatusBadgeType.staff,
        icon: FLucideIcons.userCheck,
        compact: compact,
      ),
      'admin' => StatusBadge(
        label: 'ADMIN',
        type: StatusBadgeType.admin,
        icon: FLucideIcons.shieldCheck,
        compact: compact,
      ),
      'active' => StatusBadge(
        label: 'Active',
        type: StatusBadgeType.active,
        icon: FLucideIcons.check,
        compact: compact,
      ),
      'inactive' => StatusBadge(
        label: 'Inactive',
        type: StatusBadgeType.inactive,
        icon: FLucideIcons.pauseCircle,
        compact: compact,
      ),
      'suspended' => StatusBadge(
        label: 'Suspended',
        type: StatusBadgeType.suspended,
        icon: FLucideIcons.ban,
        compact: compact,
      ),
      'today' => StatusBadge(
        label: 'Today',
        type: StatusBadgeType.scheduleToday,
        icon: FLucideIcons.calendarCheck,
        compact: compact,
      ),
      'upcoming' => StatusBadge(
        label: 'Upcoming',
        type: StatusBadgeType.scheduleUpcoming,
        icon: FLucideIcons.calendar,
        compact: compact,
      ),
      'completed' => StatusBadge(
        label: 'Completed',
        type: StatusBadgeType.scheduleCompleted,
        icon: FLucideIcons.checkCircle2,
        compact: compact,
      ),
      'pending' => StatusBadge(
        label: 'Pending',
        type: StatusBadgeType.dueSoon,
        icon: FLucideIcons.hourglass,
        compact: compact,
      ),
      'partial' => StatusBadge(
        label: 'Partial',
        type: StatusBadgeType.uncommitted,
        icon: FLucideIcons.refreshCw,
        compact: compact,
      ),
      'served' => StatusBadge(
        label: 'Served',
        type: StatusBadgeType.completeForAge,
        icon: FLucideIcons.checkCircle,
        compact: compact,
      ),
      'due_on_date' => StatusBadge(
        label: 'Due On Date',
        type: StatusBadgeType.dueSoon,
        icon: FLucideIcons.calendar,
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
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;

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
          style: context.theme.typography.body.xs3.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );

    return Semantics(
      label: 'Status: $label',
      child: FBadge(
        style: .delta(
          decoration: .value(
            BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(tokens.badgeRadius),
              border: Border.all(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
            ),
          ),
          padding: .value(
            EdgeInsets.symmetric(
              horizontal: compact ? 6 : 10,
              vertical: compact ? 2 : 4,
            ),
          ),
        ),
        child: content,
      ),
    );
  }
}
