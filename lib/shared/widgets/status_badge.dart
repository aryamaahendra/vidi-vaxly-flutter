import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../l10n/app_localizations.dart';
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
  }) : _labelBuilder = null;

  const StatusBadge._localized({
    required String Function(AppLocalizations l10n) this._labelBuilder,
    required this.type,
    this.icon,
    this.compact = false,
  }) : label = '';

  /// Factory constructors for convenient domain status mappings
  factory StatusBadge.fromStatus(String status, {bool compact = false}) {
    final normalized = status.trim().toLowerCase();
    return switch (normalized) {
      'up_to_date' || 'uptodate' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusUpToDate,
        type: StatusBadgeType.upToDate,
        icon: RemixIcons.checkbox_circle_line,
        compact: compact,
      ),
      'complete_for_age' || 'complete' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusCompleteForAge,
        type: StatusBadgeType.completeForAge,
        icon: RemixIcons.verified_badge_line,
        compact: compact,
      ),
      'overdue' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusOverdue,
        type: StatusBadgeType.overdue,
        icon: RemixIcons.error_warning_line,
        compact: compact,
      ),
      'due_soon' || 'due' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusDueSoon,
        type: StatusBadgeType.dueSoon,
        icon: RemixIcons.time_line,
        compact: compact,
      ),
      'not_yet_due' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusNotYetDue,
        type: StatusBadgeType.notYetDue,
        icon: RemixIcons.hourglass_line,
        compact: compact,
      ),
      'administered' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusAdministered,
        type: StatusBadgeType.administered,
        icon: RemixIcons.check_double_line,
        compact: compact,
      ),
      'administered_off_schedule' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusOffSchedule,
        type: StatusBadgeType.administeredOffSchedule,
        icon: RemixIcons.refresh_line,
        compact: compact,
      ),
      'committed' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.visitStatusCommitted,
        type: StatusBadgeType.committed,
        icon: RemixIcons.lock_line,
        compact: compact,
      ),
      'uncommitted' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.visitStatusUncommitted,
        type: StatusBadgeType.uncommitted,
        icon: RemixIcons.file_edit_line,
        compact: compact,
      ),
      'draft' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.visitStatusDraft,
        type: StatusBadgeType.draft,
        icon: RemixIcons.file_edit_line,
        compact: compact,
      ),
      'staff' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.roleStaff,
        type: StatusBadgeType.staff,
        icon: RemixIcons.user_follow_line,
        compact: compact,
      ),
      'admin' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.roleAdmin,
        type: StatusBadgeType.admin,
        icon: RemixIcons.shield_check_line,
        compact: compact,
      ),
      'active' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.userStatusActive,
        type: StatusBadgeType.active,
        icon: RemixIcons.check_line,
        compact: compact,
      ),
      'inactive' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.userStatusInactive,
        type: StatusBadgeType.inactive,
        icon: RemixIcons.pause_circle_line,
        compact: compact,
      ),
      'suspended' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.userStatusSuspended,
        type: StatusBadgeType.suspended,
        icon: RemixIcons.prohibited_line,
        compact: compact,
      ),
      'today' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.scheduleStatusToday,
        type: StatusBadgeType.scheduleToday,
        icon: RemixIcons.calendar_check_line,
        compact: compact,
      ),
      'upcoming' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.scheduleStatusUpcoming,
        type: StatusBadgeType.scheduleUpcoming,
        icon: RemixIcons.calendar_line,
        compact: compact,
      ),
      'completed' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.scheduleStatusCompleted,
        type: StatusBadgeType.scheduleCompleted,
        icon: RemixIcons.checkbox_circle_line,
        compact: compact,
      ),
      'unknown' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.scheduleStatusUnknown,
        type: StatusBadgeType.inactive,
        icon: RemixIcons.question_line,
        compact: compact,
      ),
      'pending' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.eligibleChildStatusPending,
        type: StatusBadgeType.dueSoon,
        icon: RemixIcons.hourglass_line,
        compact: compact,
      ),
      'partial' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.eligibleChildStatusPartial,
        type: StatusBadgeType.uncommitted,
        icon: RemixIcons.refresh_line,
        compact: compact,
      ),
      'served' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.eligibleChildStatusServed,
        type: StatusBadgeType.completeForAge,
        icon: RemixIcons.checkbox_circle_line,
        compact: compact,
      ),
      'due_on_date' => StatusBadge._localized(
        labelBuilder: (l10n) => l10n.immunizationStatusDueOnDate,
        type: StatusBadgeType.dueSoon,
        icon: RemixIcons.calendar_line,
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
  final String Function(AppLocalizations l10n)? _labelBuilder;
  final StatusBadgeType type;
  final IconData? icon;
  final bool compact;

  String _resolveLabel(AppLocalizations l10n) =>
      _labelBuilder?.call(l10n) ?? label;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final resolvedLabel = _resolveLabel(l10n);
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
        Flexible(
          child: Text(
            resolvedLabel,
            softWrap: true,
            style: context.theme.typography.body.xs3.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );

    return Semantics(
      label: l10n.statusBadgeSemantics(resolvedLabel),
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
