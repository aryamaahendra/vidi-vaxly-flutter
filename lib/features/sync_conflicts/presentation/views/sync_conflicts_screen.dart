import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/sync/sync_constants.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_state.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/sync_outbox_provider.dart';
import '../widgets/outbox_item_card.dart';

/// Displays queued Sync Outbox operations and Sync Conflicts with manual retry.
class SyncConflictsScreen extends ConsumerWidget {
  const SyncConflictsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncEngineProvider);
    final itemsAsync = ref.watch(syncOutboxItemsProvider);
    final isOnline = ref.watch(connectivityProvider).isEffectivelyOnline;
    final isPaused = ref.watch(syncPausedProvider);
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final isSyncing = syncState.status == SyncStatus.syncing;
    final canRetry = !isSyncing && isOnline && !isPaused;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: 16,
            bottom: context.floatingDockBottomPadding,
          ),
          child: ContentConstraint(
            maxWidth: 920,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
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
                                  RemixIcons.arrow_left_line,
                                  size: 20,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                        ],
                        Flexible(
                          child: Text(
                            l10n.syncConflictsTitle,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: typography.display.sm.fontSize,
                            ),
                          ),
                        ),
                      ],
                    ),
                    FButton(
                      key: const Key('sync_conflicts_retry_button'),
                      variant: FButtonVariant.outline,
                      onPress: canRetry
                          ? () => ref
                                .read(syncEngineProvider.notifier)
                                .retryOutbox()
                          : null,
                      prefix: Icon(
                        RemixIcons.refresh_line,
                        size: 16,
                        color: canRetry ? tokens.ink : tokens.inkMuted,
                      ),
                      child: Text(
                        isSyncing
                            ? l10n.syncConflictsSyncing
                            : l10n.syncConflictsRetryNow,
                      ),
                    ),
                  ],
                ),
                if (isPaused) ...[
                  const SizedBox(height: 12),
                  AppAlertBanner(
                    key: const Key('sync_conflicts_paused_banner'),
                    tone: AppAlertTone.warning,
                    message: l10n.syncConflictsPausedNotice,
                  ),
                ] else if (!isOnline) ...[
                  const SizedBox(height: 12),
                  AppAlertBanner(
                    key: const Key('sync_conflicts_offline_banner'),
                    tone: AppAlertTone.warning,
                    message: l10n.syncConflictsOfflineNotice,
                  ),
                ],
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
                  error: (err, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppAlertBanner(
                        tone: AppAlertTone.danger,
                        title: l10n.syncConflictsLoadErrorTitle,
                        message: localizeError(err, l10n),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FButton(
                          key: const Key('sync_conflicts_reload_button'),
                          variant: FButtonVariant.outline,
                          prefix: const Icon(RemixIcons.refresh_line, size: 16),
                          onPress: () =>
                              ref.invalidate(syncOutboxItemsProvider),
                          child: Text(l10n.commonRetry),
                        ),
                      ),
                    ],
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return AppSurfaceCard(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              RemixIcons.checkbox_circle_line,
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
                                height: 1.4,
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
                          OutboxItemCard(item: item),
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
