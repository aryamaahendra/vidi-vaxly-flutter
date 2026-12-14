import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/sync/sync_constants.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_state.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/sync_outbox_provider.dart';
import '../widgets/duplicate_child_nik_dialog.dart';
import '../widgets/duplicate_dose_dialog.dart';
import '../widgets/duplicate_guardian_nik_dialog.dart';
import '../widgets/version_conflict_dialog.dart';

/// Displays queued Sync Outbox operations and Sync Conflicts with manual retry.
class SyncConflictsScreen extends ConsumerWidget {
  const SyncConflictsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncEngineProvider);
    final itemsAsync = ref.watch(syncOutboxItemsProvider);
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final isSyncing = syncState.status == SyncStatus.syncing;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: ContentConstraint(
            maxWidth: 920,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (GoRouter.maybeOf(context)?.canPop() == true) ...[
                      Semantics(
                        button: true,
                        label: 'Back',
                        child: FTappable(
                          key: const Key('sync_conflicts_back_button'),
                          onPress: () => context.pop(),
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              FLucideIcons.arrowLeft,
                              size: 20,
                              color: tokens.ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    Expanded(
                      child: Text(
                        'Sync & Conflicts',
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: typography.display.sm.fontSize,
                        ),
                      ),
                    ),
                    FButton(
                      key: const Key('sync_conflicts_retry_button'),
                      variant: FButtonVariant.outline,
                      onPress: isSyncing
                          ? null
                          : () => ref
                                .read(syncEngineProvider.notifier)
                                .retryOutbox(),
                      prefix: Icon(
                        FLucideIcons.refreshCw,
                        size: 16,
                        color: tokens.ink,
                      ),
                      child: Text(isSyncing ? 'Syncing…' : 'Retry Now'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                itemsAsync.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        'Loading sync queue…',
                        style: typography.body.md.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  error: (err, _) => AppAlertBanner(
                    tone: AppAlertTone.danger,
                    title: 'Could not load sync queue',
                    message: err is AppException
                        ? err.message
                        : 'Something went wrong. Please try again.',
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return AppSurfaceCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              FLucideIcons.checkCircle2,
                              size: 32,
                              color: tokens.tealDeep,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'All Synced',
                              style: AppTheme.displayTextStyle(
                                context,
                                fontSize: typography.display.xs.fontSize,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'No pending operations or sync conflicts in the queue.',
                              textAlign: TextAlign.center,
                              style: typography.body.md.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final pendingCount = items
                        .where((i) => i.status == OutboxStatus.pending)
                        .length;
                    final syncingCount = items
                        .where((i) => i.status == OutboxStatus.inFlight)
                        .length;
                    final waitingCount = items
                        .where((i) => i.status == OutboxStatus.dependencyFailed)
                        .length;
                    final conflictCount = items
                        .where(
                          (i) =>
                              i.status == OutboxStatus.conflict ||
                              i.status == OutboxStatus.rejected,
                        )
                        .length;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            StatusBadge(
                              label: '$pendingCount Pending',
                              type: StatusBadgeType.notYetDue,
                            ),
                            if (syncingCount > 0)
                              StatusBadge(
                                label: '$syncingCount Syncing',
                                type: StatusBadgeType.administered,
                              ),
                            if (waitingCount > 0)
                              StatusBadge(
                                label: '$waitingCount Waiting on Dependency',
                                type: StatusBadgeType.dueSoon,
                              ),
                            if (conflictCount > 0)
                              StatusBadge(
                                label: '$conflictCount Conflict',
                                type: StatusBadgeType.overdue,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        for (final item in items) ...[
                          _OutboxItemCard(item: item),
                          const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OutboxItemCard extends ConsumerWidget {
  const _OutboxItemCard({required this.item});

  final SyncOutboxData item;

  Future<void> _confirmAndDiscard(BuildContext context, WidgetRef ref) async {
    final confirmed = await showFDialog<bool>(
      context: context,
      builder: (dialogContext, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (ctx, dialogStyle) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Discard this local change?',
                style: dialogStyle.titleTextStyle,
              ),
              const SizedBox(height: 8),
              Text(
                'This queued offline operation will be permanently removed and will not be synced to the server.',
                style: dialogStyle.bodyTextStyle,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FButton(
                      key: Key('confirm_discard_outbox_${item.operationId}'),
                      variant: FButtonVariant.destructive,
                      onPress: () => Navigator.of(dialogContext).pop(true),
                      child: const Text('Discard'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .discardOutboxOperation(operationId: item.operationId);
      if (!context.mounted) return;
      showFToast(
        context: context,
        title: const Text('Local change discarded.'),
        icon: const Icon(FLucideIcons.check),
      );
    } catch (e) {
      if (!context.mounted) return;
      showFToast(
        context: context,
        title: Text(
          e is AppException ? e.message : 'Failed to discard local change.',
        ),
        variant: .destructive,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final (badgeLabel, badgeType) = switch (item.status) {
      OutboxStatus.inFlight => ('Syncing', StatusBadgeType.administered),
      OutboxStatus.dependencyFailed => (
        'Waiting on Dependency',
        StatusBadgeType.dueSoon,
      ),
      OutboxStatus.conflict ||
      OutboxStatus.rejected => ('Conflict', StatusBadgeType.overdue),
      _ => ('Pending', StatusBadgeType.notYetDue),
    };

    final summary = _summarizeOutboxItem(item);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  summary.title,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: typography.body.lg.fontSize,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(label: badgeLabel, type: badgeType),
            ],
          ),
          if (summary.subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              summary.subtitle!,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Op ${item.operationId.substring(0, item.operationId.length.clamp(0, 8))} · seq #${item.seq}',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.xs.fontSize,
              color: tokens.inkMuted,
            ),
          ),
          if (item.errorCode != null || item.errorMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: item.status == 'dependency_failed'
                    ? tokens.ochreSoft
                    : tokens.coralSoft,
                borderRadius: BorderRadius.circular(tokens.innerRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.errorCode != null)
                    Text(
                      item.errorCode!,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: typography.body.xs.fontSize,
                        color: item.status == 'dependency_failed'
                            ? tokens.warnText
                            : tokens.crimson,
                      ),
                    ),
                  if (item.errorMessage != null) ...[
                    if (item.errorCode != null) const SizedBox(height: 2),
                    Text(
                      item.errorMessage!,
                      style: typography.body.sm.copyWith(
                        color: item.status == 'dependency_failed'
                            ? tokens.warnText
                            : tokens.crimson,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (item.status == OutboxStatus.conflict ||
              item.status == OutboxStatus.rejected) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  if (item.status == OutboxStatus.rejected ||
                      !_isResolvableConflict(item.errorCode))
                    FButton(
                      key: Key('discard_outbox_${item.operationId}'),
                      variant: FButtonVariant.outline,
                      onPress: () => _confirmAndDiscard(context, ref),
                      prefix: Icon(
                        FLucideIcons.trash2,
                        size: 16,
                        color: tokens.crimson,
                      ),
                      child: const Text('Discard Local Change'),
                    ),
                  if (_isResolvableConflict(item.errorCode))
                    FButton(
                      key: Key('resolve_conflict_${item.operationId}'),
                      onPress: () => _openResolutionDialog(context, item),
                      prefix: Icon(
                        FLucideIcons.wrench,
                        size: 16,
                        color: tokens.onPrimary,
                      ),
                      child: const Text('Resolve Conflict'),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

bool _isResolvableConflict(String? errorCode) {
  return switch (errorCode) {
    SyncErrorCode.versionConflict ||
    SyncErrorCode.duplicateChildNik ||
    SyncErrorCode.duplicateGuardianNik ||
    SyncErrorCode.duplicateImmunizationDose => true,
    _ => false,
  };
}

void _openResolutionDialog(BuildContext context, SyncOutboxData item) {
  switch (item.errorCode) {
    case SyncErrorCode.versionConflict:
      showVersionConflictDialog(context, item: item);
    case SyncErrorCode.duplicateChildNik:
      showDuplicateChildNikDialog(context, item: item);
    case SyncErrorCode.duplicateGuardianNik:
      showDuplicateGuardianNikDialog(context, item: item);
    case SyncErrorCode.duplicateImmunizationDose:
      showDuplicateDoseDialog(context, item: item);
  }
}

({String title, String? subtitle}) _summarizeOutboxItem(SyncOutboxData item) {
  Map<String, dynamic> payload = const {};
  try {
    final decoded = jsonDecode(item.payloadJson);
    if (decoded is Map<String, dynamic>) {
      payload = decoded;
    }
  } catch (_) {}

  final childName = payload['name'] ?? payload['fullName'];

  return switch (item.type) {
    OutboxOpType.createChild => (
      title: 'Register Child · ${childName ?? 'Unnamed'}',
      subtitle: payload['nik'] != null ? 'NIK: ${payload['nik']}' : null,
    ),
    OutboxOpType.updateChild => (
      title: 'Update Child · ${childName ?? item.targetServerId ?? ''}',
      subtitle: null,
    ),
    OutboxOpType.createVisit => (
      title: 'New Visit',
      subtitle: payload['visitDate'] != null
          ? 'Date: ${payload['visitDate']}'
          : null,
    ),
    OutboxOpType.updateVisit => (
      title: 'Update Visit',
      subtitle: payload['visitDate'] != null
          ? 'Date: ${payload['visitDate']}'
          : null,
    ),
    OutboxOpType.commitVisit => (
      title: 'Commit Visit',
      subtitle: item.targetServerId ?? item.targetClientId,
    ),
    _ => (title: item.type, subtitle: null),
  };
}
