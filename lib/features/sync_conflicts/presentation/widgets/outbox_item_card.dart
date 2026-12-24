import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/sync/sync_constants.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_state.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import 'conflict_dialog_helpers.dart';
import 'duplicate_child_nik_dialog.dart';
import 'duplicate_dose_dialog.dart';
import 'duplicate_guardian_nik_dialog.dart';
import 'version_conflict_dialog.dart';

/// Card presenting a single queued Sync Outbox item with conflict resolution
/// and discard actions.
class OutboxItemCard extends ConsumerWidget {
  const OutboxItemCard({super.key, required this.item});

  final SyncOutboxData item;

  Future<void> _confirmAndDiscard(BuildContext context, WidgetRef ref) async {
    final impact = await ref
        .read(syncEngineProvider.notifier)
        .previewDiscardImpact(operationId: item.operationId);
    if (!context.mounted) return;

    final confirmed = await showFDialog<bool>(
      context: context,
      builder: (dialogContext, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (ctx, dialogStyle) {
          final maxHeight = MediaQuery.sizeOf(ctx).height * 0.75;
          final bodyText =
              impact.isProvisionalChild && impact.affectedVisitCount > 0
              ? ctx.l10n.syncOutboxDiscardChildImpact(
                  impact.childName ?? ctx.l10n.syncOutboxUnnamedChild,
                  impact.affectedVisitCount,
                )
              : ctx.l10n.syncOutboxDiscardDialogBody;
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ctx.l10n.syncOutboxDiscardDialogTitle,
                    style: AppTheme.displayTextStyle(
                      ctx,
                      fontSize: ctx.theme.typography.display.xs.fontSize,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bodyText,
                    style: dialogStyle.bodyTextStyle.copyWith(height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FButton(
                        variant: FButtonVariant.outline,
                        onPress: () => Navigator.of(dialogContext).pop(false),
                        child: Text(ctx.l10n.commonCancel),
                      ),
                      FButton(
                        key: Key('confirm_discard_outbox_${item.operationId}'),
                        variant: FButtonVariant.destructive,
                        onPress: () => Navigator.of(dialogContext).pop(true),
                        child: Text(ctx.l10n.syncOutboxDiscardConfirm),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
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
        icon: const Icon(RemixIcons.check_line),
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
    final isOnline = ref.watch(connectivityProvider).isEffectivelyOnline;
    final isPaused = ref.watch(syncPausedProvider);
    final isSyncing = ref.watch(
      syncEngineProvider.select((s) => s.status == SyncStatus.syncing),
    );
    final canRetryItem = isOnline && !isPaused && !isSyncing;
    final isRetryableReject =
        item.status == OutboxStatus.rejected &&
        isRetryableRejection(item.errorCode);
    final isWarning = item.status == OutboxStatus.dependencyFailed;
    final bannerBg = isWarning ? tokens.ochreSoft : tokens.coralSoft;
    final bannerFg = isWarning ? tokens.warnText : tokens.crimson;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                summary.title,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: typography.body.lg.fontSize,
                ),
              ),
              StatusBadge(label: badgeLabel, type: badgeType),
            ],
          ),
          if (summary.subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              summary.subtitle!,
              style: summary.monoSubtitle
                  ? AppTheme.monoTextStyle(
                      context,
                      fontSize: typography.body.sm.fontSize,
                      color: tokens.inkMuted,
                    )
                  : typography.body.sm.copyWith(color: tokens.inkMuted),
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
                color: bannerBg,
                borderRadius: BorderRadius.circular(tokens.innerRadius),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizeSyncErrorCode(item.errorCode, l10n),
                    style: typography.body.sm.copyWith(
                      color: bannerFg,
                      height: 1.4,
                    ),
                  ),
                  if (item.errorCode != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.errorCode!,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: typography.body.xs.fontSize,
                        color: bannerFg,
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
            Wrap(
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
                      RemixIcons.delete_bin_line,
                      size: 16,
                      color: tokens.crimson,
                    ),
                    child: Flexible(
                      child: Text(
                        l10n.syncOutboxDiscardLocalChange,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                if (isRetryableReject)
                  FButton(
                    key: Key('retry_outbox_${item.operationId}'),
                    variant: FButtonVariant.outline,
                    onPress: canRetryItem
                        ? () => ref
                              .read(syncEngineProvider.notifier)
                              .retryOutboxItem(operationId: item.operationId)
                        : null,
                    prefix: Icon(
                      RemixIcons.refresh_line,
                      size: 16,
                      color: canRetryItem ? tokens.ink : tokens.inkMuted,
                    ),
                    child: Flexible(
                      child: Text(
                        l10n.syncOutboxRetryItem,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                if (_isResolvableConflict(item.errorCode))
                  FButton(
                    key: Key('resolve_conflict_${item.operationId}'),
                    onPress: () => _openResolutionDialog(context, item),
                    prefix: Icon(
                      RemixIcons.wrench_line,
                      size: 16,
                      color: tokens.onPrimary,
                    ),
                    child: Flexible(
                      child: Text(
                        l10n.syncOutboxResolveConflict,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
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

({String title, String? subtitle, bool monoSubtitle}) _summarizeOutboxItem(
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
      monoSubtitle: true,
    ),
    OutboxOpType.updateChild => (
      title: l10n.syncOutboxOpUpdateChild(
        childName ?? item.targetServerId ?? '',
      ),
      subtitle: null,
      monoSubtitle: false,
    ),
    OutboxOpType.createVisit => (
      title: l10n.syncOutboxOpNewVisit,
      subtitle: visitSubtitle(),
      monoSubtitle: true,
    ),
    OutboxOpType.updateVisit => (
      title: l10n.syncOutboxOpUpdateVisit,
      subtitle: visitSubtitle(),
      monoSubtitle: true,
    ),
    OutboxOpType.commitVisit => (
      title: l10n.syncOutboxOpCommitVisit,
      subtitle: item.targetServerId ?? item.targetClientId,
      monoSubtitle: true,
    ),
    _ => (title: item.type, subtitle: null, monoSubtitle: false),
  };
}
