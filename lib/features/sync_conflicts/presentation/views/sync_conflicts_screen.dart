import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/date_utils.dart';
import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/sync/sync_constants.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/sync_outbox_provider.dart';
import '../widgets/conflict_dialog_helpers.dart';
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
    final l10n = context.l10n;
    final isSyncing = syncState.status == SyncStatus.syncing;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 16),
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
                        label: l10n.commonBack,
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
                        l10n.syncConflictsTitle,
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
                      child: Text(
                        isSyncing
                            ? l10n.syncConflictsSyncing
                            : l10n.syncConflictsRetryNow,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                itemsAsync.when(
                  loading: () => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Center(
                      child: Text(
                        l10n.syncConflictsLoading,
                        style: typography.body.md.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ),
                  ),
                  error: (err, _) => AppAlertBanner(
                    tone: AppAlertTone.danger,
                    title: l10n.syncConflictsLoadErrorTitle,
                    message: localizeError(err, l10n),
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
                              l10n.syncConflictsAllSyncedTitle,
                              style: AppTheme.displayTextStyle(
                                context,
                                fontSize: typography.display.xs.fontSize,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.syncConflictsAllSyncedSubtitle,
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
                              label: l10n.syncConflictsCountPending(
                                pendingCount,
                              ),
                              type: StatusBadgeType.notYetDue,
                            ),
                            if (syncingCount > 0)
                              StatusBadge(
                                label: l10n.syncConflictsCountSyncing(
                                  syncingCount,
                                ),
                                type: StatusBadgeType.administered,
                              ),
                            if (waitingCount > 0)
                              StatusBadge(
                                label: l10n.syncConflictsCountDependency(
                                  waitingCount,
                                ),
                                type: StatusBadgeType.dueSoon,
                              ),
                            if (conflictCount > 0)
                              StatusBadge(
                                label: l10n.syncConflictsCountConflict(
                                  conflictCount,
                                ),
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
                ctx.l10n.syncOutboxDiscardDialogTitle,
                style: dialogStyle.titleTextStyle,
              ),
              const SizedBox(height: 8),
              Text(
                ctx.l10n.syncOutboxDiscardDialogBody,
                style: dialogStyle.bodyTextStyle,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(false),
                      child: Text(ctx.l10n.commonCancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FButton(
                      key: Key('confirm_discard_outbox_${item.operationId}'),
                      variant: FButtonVariant.destructive,
                      onPress: () => Navigator.of(dialogContext).pop(true),
                      child: Text(ctx.l10n.syncOutboxDiscardConfirm),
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
        title: LocalizedText((l10n) => l10n.syncOutboxDiscardSuccessToast),
        icon: const Icon(FLucideIcons.check),
      );
    } catch (e) {
      if (!context.mounted) return;
      showFToast(
        context: context,
        title: LocalizedText((l10n) => localizeError(e, l10n)),
        variant: .destructive,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final (badgeLabel, badgeType) = switch (item.status) {
      OutboxStatus.inFlight => (
        l10n.syncOutboxStatusSyncing,
        StatusBadgeType.administered,
      ),
      OutboxStatus.dependencyFailed => (
        l10n.syncOutboxStatusDependency,
        StatusBadgeType.dueSoon,
      ),
      OutboxStatus.conflict || OutboxStatus.rejected => (
        l10n.syncOutboxStatusConflict,
        StatusBadgeType.overdue,
      ),
      _ => (l10n.syncOutboxStatusPending, StatusBadgeType.notYetDue),
    };

    final summary = _summarizeOutboxItem(item, l10n);
    final shortOpId = item.operationId.substring(
      0,
      item.operationId.length.clamp(0, 8),
    );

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
            l10n.syncOutboxOpMeta(shortOpId, item.seq),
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
                  if (item.errorCode != null) const SizedBox(height: 2),
                  Text(
                    localizeSyncErrorCode(item.errorCode, l10n),
                    style: typography.body.sm.copyWith(
                      color: item.status == 'dependency_failed'
                          ? tokens.warnText
                          : tokens.crimson,
                    ),
                  ),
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
                      child: Text(l10n.syncOutboxDiscardLocalChange),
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
                      child: Text(l10n.syncOutboxResolveConflict),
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

({String title, String? subtitle}) _summarizeOutboxItem(
  SyncOutboxData item,
  AppLocalizations l10n,
) {
  Map<String, dynamic> payload = const {};
  try {
    final decoded = jsonDecode(item.payloadJson);
    if (decoded is Map<String, dynamic>) {
      payload = decoded;
    }
  } catch (_) {}

  String? visitSubtitle() {
    final raw = payload['visitDate']?.toString();
    if (raw == null) return null;
    final date = DateTime.tryParse(raw);
    return l10n.syncOutboxDateSubtitle(
      date == null ? raw : formatUtcDate(toUtcMidnight(date), l10n: l10n),
    );
  }

  final childName = (payload['name'] ?? payload['fullName'])?.toString();

  return switch (item.type) {
    OutboxOpType.createChild => (
      title: l10n.syncOutboxOpRegisterChild(
        childName ?? l10n.syncOutboxUnnamedChild,
      ),
      subtitle: payload['nik'] != null
          ? l10n.syncOutboxNikSubtitle('${payload['nik']}')
          : null,
    ),
    OutboxOpType.updateChild => (
      title: l10n.syncOutboxOpUpdateChild(
        childName ?? item.targetServerId ?? '',
      ),
      subtitle: null,
    ),
    OutboxOpType.createVisit => (
      title: l10n.syncOutboxOpNewVisit,
      subtitle: visitSubtitle(),
    ),
    OutboxOpType.updateVisit => (
      title: l10n.syncOutboxOpUpdateVisit,
      subtitle: visitSubtitle(),
    ),
    OutboxOpType.commitVisit => (
      title: l10n.syncOutboxOpCommitVisit,
      subtitle: item.targetServerId ?? item.targetClientId,
    ),
    _ => (title: item.type, subtitle: null),
  };
}
