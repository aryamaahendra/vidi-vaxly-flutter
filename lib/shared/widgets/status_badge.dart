import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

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
  }) : _statusKey = null;

  const StatusBadge._fromKey({
    required String this._statusKey,
    required this.type,
    this.icon,
    this.compact = false,
  }) : label = '';

  /// Factory constructors for convenient domain status mappings
  factory StatusBadge.fromStatus(String status, {bool compact = false}) {
    final normalized = status.trim().toLowerCase();
    return switch (normalized) {
      'up_to_date' || 'uptodate' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.upToDate,
        icon: FLucideIcons.checkCircle,
        compact: compact,
      ),
      'complete_for_age' || 'complete' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.completeForAge,
        icon: FLucideIcons.badgeCheck,
        compact: compact,
      ),
      'overdue' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.overdue,
        icon: FLucideIcons.alertCircle,
        compact: compact,
      ),
      'due_soon' || 'due' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.dueSoon,
        icon: FLucideIcons.clock,
        compact: compact,
      ),
      'not_yet_due' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.notYetDue,
        icon: FLucideIcons.hourglass,
        compact: compact,
      ),
      'administered' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.administered,
        icon: FLucideIcons.checkCheck,
        compact: compact,
      ),
      'administered_off_schedule' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.administeredOffSchedule,
        icon: FLucideIcons.refreshCw,
        compact: compact,
      ),
      'committed' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.committed,
        icon: FLucideIcons.lock,
        compact: compact,
      ),
      'uncommitted' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.uncommitted,
        icon: FLucideIcons.fileEdit,
        compact: compact,
      ),
      'draft' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.draft,
        icon: FLucideIcons.fileEdit,
        compact: compact,
      ),
      'staff' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.staff,
        icon: FLucideIcons.userCheck,
        compact: compact,
      ),
      'admin' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.admin,
        icon: FLucideIcons.shieldCheck,
        compact: compact,
      ),
      'active' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.active,
        icon: FLucideIcons.check,
        compact: compact,
      ),
      'inactive' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.inactive,
        icon: FLucideIcons.pauseCircle,
        compact: compact,
      ),
      'suspended' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.suspended,
        icon: FLucideIcons.ban,
        compact: compact,
      ),
      'today' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.scheduleToday,
        icon: FLucideIcons.calendarCheck,
        compact: compact,
      ),
      'upcoming' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.scheduleUpcoming,
        icon: FLucideIcons.calendar,
        compact: compact,
      ),
      'completed' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.scheduleCompleted,
        icon: FLucideIcons.checkCircle2,
        compact: compact,
      ),
      'pending' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.dueSoon,
        icon: FLucideIcons.hourglass,
        compact: compact,
      ),
      'partial' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.uncommitted,
        icon: FLucideIcons.refreshCw,
        compact: compact,
      ),
      'served' => StatusBadge._fromKey(
        statusKey: normalized,
        type: StatusBadgeType.completeForAge,
        icon: FLucideIcons.checkCircle,
        compact: compact,
      ),
      'due_on_date' => StatusBadge._fromKey(
        statusKey: normalized,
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
  final String? _statusKey;
  final StatusBadgeType type;
  final IconData? icon;
  final bool compact;

  String _resolveLabel(AppLocalizations l10n) {
    final key = _statusKey;
    if (key == null) return label;
    return switch (key) {
      'up_to_date' || 'uptodate' => l10n.immunizationStatusUpToDate,
      'complete_for_age' || 'complete' => l10n.immunizationStatusCompleteForAge,
      'overdue' => l10n.immunizationStatusOverdue,
      'due_soon' || 'due' => l10n.immunizationStatusDueSoon,
      'not_yet_due' => l10n.immunizationStatusNotYetDue,
      'administered' => l10n.immunizationStatusAdministered,
      'administered_off_schedule' => l10n.immunizationStatusOffSchedule,
      'committed' => l10n.visitStatusCommitted,
      'uncommitted' => l10n.visitStatusUncommitted,
      'draft' => l10n.visitStatusDraft,
      'staff' => l10n.roleStaff,
      'admin' => l10n.roleAdmin,
      'active' => l10n.userStatusActive,
      'inactive' => l10n.userStatusInactive,
      'suspended' => l10n.userStatusSuspended,
      'today' => l10n.scheduleStatusToday,
      'upcoming' => l10n.scheduleStatusUpcoming,
      'completed' => l10n.scheduleStatusCompleted,
      'pending' => l10n.eligibleChildStatusPending,
      'partial' => l10n.eligibleChildStatusPartial,
      'served' => l10n.eligibleChildStatusServed,
      'due_on_date' => l10n.immunizationStatusDueOnDate,
      _ => label,
    };
  }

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
        Text(
          resolvedLabel,
          style: context.theme.typography.body.xs3.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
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
