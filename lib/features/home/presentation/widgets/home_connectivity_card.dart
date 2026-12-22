import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/sync/offline_read_helper.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_state.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Dashboard card displaying connectivity mode, sync freshness, and offline/sync controls.
///
/// Placed directly below [HomeUserHeader] on [HomePage], replacing the old
/// persistent top bar so every screen keeps maximum vertical workspace.
class HomeConnectivityCard extends ConsumerWidget {
  const HomeConnectivityCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityProvider);
    final syncState = ref.watch(syncEngineProvider);
    final session = ref.watch(sessionProvider);
    final servingCached = ref.watch(servingCachedDataProvider);
    final cachedFetchedAt = ref.watch(cachedDataFetchedAtProvider);

    final data = _ConnectivityCardData.from(
      context: context,
      connectivity: connectivity,
      syncState: syncState,
      isOfflineSession:
          session is SessionAuthenticated && session.isOfflineSession,
      servingCached: servingCached,
      cachedFetchedAt: cachedFetchedAt,
    );

    Future<void> onToggleOffline() async {
      if (!data.isManualOffline) {
        final confirmed = await showFDialog<bool>(
          context: context,
          builder: (ctx, style, animation) => AppConfirmDialog(
            animation: animation,
            canPop: true,
            title: ctx.l10n.connectivitySwitchOfflineTitle,
            message: ctx.l10n.connectivitySwitchOfflineMessage,
            cancelLabel: ctx.l10n.commonCancel,
            confirmLabel: ctx.l10n.connectivityWorkOffline,
            confirmKey: const Key('confirm_work_offline_button'),
            isDestructive: true,
            onCancel: () => Navigator.of(ctx).pop(false),
            onConfirm: () => Navigator.of(ctx).pop(true),
          ),
        );
        if (confirmed != true || !context.mounted) return;
      }

      ref.read(connectivityProvider.notifier).toggleManualOffline();
    }

    Future<void> onSyncNow() async {
      if (data.syncStatus == SyncStatus.pausedAuthRequired) {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.connectivitySyncPaused),
          icon: const Icon(RemixIcons.alert_line),
          variant: FToastVariant.destructive,
        );
        return;
      }

      if (!data.isOnline) {
        showFToast(
          context: context,
          title: LocalizedText(
            (l10n) => l10n.connectivitySyncUnavailableOffline,
          ),
          icon: const Icon(RemixIcons.wifi_off_line),
        );
        return;
      }

      await ref.read(syncEngineProvider.notifier).syncNow();
      if (!context.mounted) return;

      final after = ref.read(syncEngineProvider);
      if (after.status == SyncStatus.pausedAuthRequired) {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.connectivitySyncPaused),
          icon: const Icon(RemixIcons.alert_line),
          variant: FToastVariant.destructive,
        );
      } else if (after.status == SyncStatus.error) {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.connectivitySyncFailed),
          icon: const Icon(RemixIcons.error_warning_line),
          variant: FToastVariant.destructive,
        );
      } else if (after.status == SyncStatus.offline) {
        showFToast(
          context: context,
          title: LocalizedText(
            (l10n) => l10n.connectivitySyncUnavailableOffline,
          ),
          icon: const Icon(RemixIcons.wifi_off_line),
        );
      } else if (after.conflictCount > 0) {
        showFToast(
          context: context,
          title: LocalizedText(
            (l10n) => l10n.connectivitySyncConflictsFound(after.conflictCount),
          ),
          icon: const Icon(RemixIcons.alert_line),
        );
      } else {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.connectivitySyncComplete),
          icon: const Icon(RemixIcons.check_line),
        );
      }
    }

    void onOpenSyncQueue() =>
        GoRouter.maybeOf(context)?.push('/sync-conflicts');

    final tokens = context.visualTokens;

    return AppSurfaceCard(
      key: const Key('home_connectivity_card'),
      color: data.cardBackground,
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Scale the inline-row threshold with the user's text scale so
          // enlarged accessibility fonts stack cleanly instead of overflowing.
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final isWide = constraints.maxWidth >= 660 * textScale;

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: _StatusHeader(data: data)),
                const SizedBox(width: 16),
                SizedBox(
                  width: 280,
                  child: _ActionControls(
                    data: data,
                    onToggleOffline: onToggleOffline,
                    onSyncNow: onSyncNow,
                    onOpenSyncQueue: onOpenSyncQueue,
                  ),
                ),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              _StatusHeader(data: data),
              const SizedBox(height: 12),
              FDivider(
                style: .delta(
                  color: tokens.divider,
                  width: 1,
                  padding: .value(EdgeInsets.zero),
                ),
              ),
              const SizedBox(height: 12),
              _ActionControls(
                data: data,
                onToggleOffline: onToggleOffline,
                onSyncNow: onSyncNow,
                onOpenSyncQueue: onOpenSyncQueue,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ConnectivityCardData {
  const _ConnectivityCardData({
    required this.label,
    required this.icon,
    required this.iconBackground,
    required this.iconForeground,
    required this.cardBackground,
    required this.pendingCount,
    required this.conflictCount,
    required this.syncedTimestamp,
    required this.isOnline,
    required this.isManualOffline,
    required this.isSyncing,
    required this.isOfflineSession,
    required this.servingCached,
    required this.cachedTimestamp,
    required this.syncStatus,
    this.syncErrorMessage,
  });

  final String label;
  final IconData icon;
  final Color iconBackground;
  final Color iconForeground;
  final Color cardBackground;
  final int pendingCount;
  final int conflictCount;
  final String? syncedTimestamp;
  final bool isOnline;
  final bool isManualOffline;
  final bool isSyncing;
  final bool isOfflineSession;
  final bool servingCached;
  final String? cachedTimestamp;
  final SyncStatus syncStatus;
  final String? syncErrorMessage;

  bool get hasSecondaryMeta => isOfflineSession || servingCached;

  static String _formatHm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  factory _ConnectivityCardData.from({
    required BuildContext context,
    required ConnectivityState connectivity,
    required SyncEngineState syncState,
    required bool isOfflineSession,
    required bool servingCached,
    required DateTime? cachedFetchedAt,
  }) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final (label, icon, iconBg, iconFg, cardBg) = switch (connectivity.mode) {
      ConnectivityMode.online => (
        l10n.connectivityOnline,
        RemixIcons.wifi_line,
        tokens.primarySoft,
        tokens.tealDeep,
        tokens.surface,
      ),
      ConnectivityMode.offlineAuto => (
        l10n.connectivityOfflineAuto,
        RemixIcons.wifi_off_line,
        tokens.warnIconBg,
        tokens.warnText,
        tokens.ochreSoft,
      ),
      ConnectivityMode.offlineManual => (
        l10n.connectivityOfflineManual,
        RemixIcons.cloud_off_line,
        tokens.dangerIconBg,
        tokens.crimson,
        tokens.coralSoft,
      ),
    };

    return _ConnectivityCardData(
      label: label,
      icon: icon,
      iconBackground: iconBg,
      iconForeground: iconFg,
      cardBackground: cardBg,
      pendingCount: syncState.pendingCount,
      conflictCount: syncState.conflictCount,
      syncedTimestamp: syncState.lastSyncedAt != null
          ? _formatHm(syncState.lastSyncedAt!)
          : null,
      isOnline: connectivity.mode == ConnectivityMode.online,
      isManualOffline: connectivity.isManualOffline,
      isSyncing: syncState.status == SyncStatus.syncing,
      isOfflineSession: isOfflineSession,
      servingCached: servingCached,
      cachedTimestamp: cachedFetchedAt != null
          ? _formatHm(cachedFetchedAt)
          : null,
      syncStatus: syncState.status,
      syncErrorMessage: syncState.errorMessage,
    );
  }
}

class _StatusHeader extends StatelessWidget {
  const _StatusHeader({required this.data});

  final _ConnectivityCardData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: data.iconBackground,
              borderRadius: BorderRadius.circular(tokens.innerRadius),
              border: Border.all(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
            ),
            child: Icon(data.icon, size: 19, color: data.iconForeground),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    data.label,
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: typography.body.md.fontSize,
                      color: tokens.ink,
                    ),
                  ),
                  if (data.pendingCount > 0)
                    _PendingBadge(count: data.pendingCount),
                ],
              ),
              const SizedBox(height: 2),
              _SyncSubtitle(data: data),
              if (data.hasSecondaryMeta) ...[
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    style: typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                      height: 1.4,
                    ),
                    children: [
                      if (data.isOfflineSession)
                        TextSpan(text: context.l10n.connectivityOfflineSession),
                      if (data.isOfflineSession && data.servingCached)
                        const TextSpan(text: ' · '),
                      if (data.servingCached)
                        TextSpan(
                          text: context.l10n.connectivityViewingCachedData,
                        ),
                      if (data.servingCached && data.cachedTimestamp != null)
                        TextSpan(
                          text: ' (${data.cachedTimestamp})',
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: typography.body.xs.fontSize,
                            color: tokens.inkMuted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PendingBadge extends StatelessWidget {
  const _PendingBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return FBadge(
      style: .delta(
        padding: .value(const EdgeInsets.symmetric(horizontal: 7, vertical: 2)),
        decoration: .value(
          BoxDecoration(
            color: tokens.ochreSoft,
            borderRadius: BorderRadius.circular(tokens.badgeRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
        labelTextStyle: .value(
          AppTheme.monoTextStyle(
            context,
            fontSize: typography.body.xs2.fontSize,
            fontWeight: FontWeight.w600,
            color: tokens.warnText,
          ),
        ),
      ),
      child: Text(context.l10n.connectivityPendingCount(count)),
    );
  }
}

class _SyncSubtitle extends StatelessWidget {
  const _SyncSubtitle({required this.data});

  final _ConnectivityCardData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final baseStyle = typography.body.xs.copyWith(
      color: tokens.inkMuted,
      height: 1.4,
    );

    // Prioritize active failures, paused auth, conflicts, and pending queue
    // items over last-synced timestamps or the "All changes synced" fallback.
    if (data.syncStatus == SyncStatus.syncing) {
      return Text(l10n.connectivitySyncing, style: baseStyle);
    }

    if (data.syncStatus == SyncStatus.pausedAuthRequired) {
      return Text(
        l10n.connectivitySyncPaused,
        style: baseStyle.copyWith(color: tokens.warnText),
      );
    }

    if (data.syncStatus == SyncStatus.error) {
      return Text(
        l10n.connectivitySyncFailed,
        style: baseStyle.copyWith(color: tokens.crimson),
      );
    }

    if (data.conflictCount > 0) {
      return Text(
        l10n.connectivitySyncConflictsFound(data.conflictCount),
        style: baseStyle.copyWith(color: tokens.crimson),
      );
    }

    if (data.pendingCount > 0) {
      return Text(
        l10n.connectivitySyncPending(data.pendingCount),
        style: baseStyle.copyWith(color: tokens.warnText),
      );
    }

    if (!data.isOnline) {
      return Text(l10n.connectivityChangesSavedLocally, style: baseStyle);
    }

    if (data.syncedTimestamp != null) {
      return Text.rich(
        TextSpan(
          style: baseStyle,
          children: [
            TextSpan(text: l10n.connectivityLastSynced),
            TextSpan(
              text: data.syncedTimestamp,
              style: AppTheme.monoTextStyle(
                context,
                fontSize: typography.body.xs.fontSize,
                fontWeight: FontWeight.w600,
                color: tokens.inkMuted,
              ),
            ),
          ],
        ),
      );
    }

    return Text(l10n.connectivityAllChangesSynced, style: baseStyle);
  }
}

class _ActionControls extends StatelessWidget {
  const _ActionControls({
    required this.data,
    required this.onToggleOffline,
    required this.onSyncNow,
    required this.onOpenSyncQueue,
  });

  final _ConnectivityCardData data;
  final VoidCallback onToggleOffline;
  final VoidCallback onSyncNow;
  final VoidCallback onOpenSyncQueue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;

    final toggleButton = _CardActionButton(
      key: const Key('work_offline_toggle'),
      icon: data.isManualOffline
          ? RemixIcons.wifi_line
          : RemixIcons.cloud_off_line,
      label: data.isManualOffline
          ? l10n.connectivityGoOnline
          : l10n.connectivityWorkOffline,
      backgroundColor: data.isManualOffline ? tokens.surface : tokens.coralSoft,
      foregroundColor: data.isManualOffline ? tokens.tealDeep : tokens.crimson,
      onPress: onToggleOffline,
    );

    final syncButton = FButton(
      key: const Key('sync_now_button'),
      variant: .primary,
      size: .lg,
      prefix: const ExcludeSemantics(
        child: Icon(RemixIcons.refresh_line, size: 18),
      ),
      onPress: data.isSyncing ? null : onSyncNow,
      child: Flexible(
        child: Text(
          data.isSyncing ? l10n.connectivitySyncing : l10n.connectivitySyncNow,
          maxLines: 2,
          textAlign: TextAlign.center,
        ),
      ),
    );

    final conflictCount = data.conflictCount;
    final tooltipText = conflictCount > 0
        ? l10n.connectivitySyncQueueWithConflicts(conflictCount)
        : l10n.connectivitySyncQueue;

    final queueButton = FTooltip(
      tipBuilder: (context, _) => Text(tooltipText),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          FButton.icon(
            key: const Key('sync_queue_button'),
            variant: .outline,
            size: .lg,
            semanticsLabel: conflictCount > 0
                ? l10n.connectivityOpenSyncQueueWithConflicts(conflictCount)
                : l10n.connectivityOpenSyncQueue,
            onPress: onOpenSyncQueue,
            child: Icon(RemixIcons.list_check_3, size: 20, color: tokens.ink),
          ),
          if (conflictCount > 0)
            PositionedDirectional(
              top: -5,
              end: -5,
              child: _ConflictBadge(count: conflictCount),
            ),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        syncButton,
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackRow = constraints.maxWidth < 210 * textScale;
            if (stackRow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  toggleButton,
                  const SizedBox(height: 8),
                  queueButton,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: toggleButton),
                const SizedBox(width: 8),
                queueButton,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ConflictBadge extends StatelessWidget {
  const _ConflictBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final label = count > 99 ? '99+' : '$count';

    return FBadge(
      key: const Key('sync_conflict_badge'),
      variant: .destructive,
      style: .delta(
        padding: .value(const EdgeInsets.symmetric(horizontal: 6, vertical: 2)),
        decoration: .value(
          BoxDecoration(
            color: tokens.coral,
            borderRadius: BorderRadius.circular(tokens.badgeRadius),
            border: Border.all(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
        labelTextStyle: .value(
          AppTheme.monoTextStyle(
            context,
            fontSize: typography.body.xs2.fontSize,
            fontWeight: FontWeight.w700,
            color: tokens.onCoral,
          ),
        ),
      ),
      child: Text(label),
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPress,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return FButton(
      variant: .outline,
      size: .lg,
      style: .delta(
        decoration: .delta([
          .all(
            .value(
              BoxDecoration(
                color: backgroundColor,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
            ),
          ),
        ]),
        contentStyle: .delta(
          textStyle: .delta([
            .all(
              .value(
                typography.body.sm.copyWith(
                  color: foregroundColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ]),
          iconStyle: .delta([
            .all(.value(IconThemeData(size: 18, color: foregroundColor))),
          ]),
        ),
      ),
      prefix: ExcludeSemantics(child: Icon(icon, size: 18)),
      onPress: onPress,
      child: Flexible(
        child: Text(label, maxLines: 2, textAlign: TextAlign.center),
      ),
    );
  }
}
