import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/sync/offline_read_helper.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../core/sync/sync_state.dart';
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
          builder: (ctx, style, animation) => FDialog(
            style: style,
            animation: animation,
            builder: (ctx, dialogStyle) => Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    ctx.l10n.connectivitySwitchOfflineTitle,
                    style: dialogStyle.titleTextStyle,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ctx.l10n.connectivitySwitchOfflineMessage,
                    style: dialogStyle.bodyTextStyle,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: FButton.raw(
                          variant: .outline,
                          onPress: () => Navigator.of(ctx).pop(false),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Text(
                              ctx.l10n.commonCancel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FButton.raw(
                          key: const Key('confirm_work_offline_button'),
                          variant: .destructive,
                          onPress: () => Navigator.of(ctx).pop(true),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Text(
                              ctx.l10n.connectivityWorkOffline,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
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
      }

      ref.read(connectivityProvider.notifier).toggleManualOffline();
    }

    void onSyncNow() => ref.read(syncEngineProvider.notifier).syncNow();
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
              Container(height: 1, color: tokens.divider),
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
        FLucideIcons.wifi,
        tokens.primarySoft,
        tokens.tealDeep,
        tokens.surface,
      ),
      ConnectivityMode.offlineAuto => (
        l10n.connectivityOfflineAuto,
        FLucideIcons.wifiOff,
        tokens.warnIconBg,
        tokens.warnText,
        tokens.ochreSoft,
      ),
      ConnectivityMode.offlineManual => (
        l10n.connectivityOfflineManual,
        FLucideIcons.cloudOff,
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
              border: Border.all(color: tokens.borderColor, width: 1.25),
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
                      fontSize: 15,
                      color: tokens.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                    style: typography.body.xs.copyWith(color: tokens.inkMuted),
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
                            fontSize: 11,
                            color: tokens.inkMuted,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.ochreSoft,
        borderRadius: BorderRadius.circular(tokens.badgeRadius),
        border: Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Text(
        context.l10n.connectivityPendingCount(count),
        style: AppTheme.monoTextStyle(
          context,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: tokens.warnText,
        ),
      ),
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

    if (data.syncedTimestamp != null) {
      return Text.rich(
        TextSpan(
          style: typography.body.xs.copyWith(color: tokens.inkMuted),
          children: [
            TextSpan(text: context.l10n.connectivityLastSynced),
            TextSpan(
              text: data.syncedTimestamp,
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.inkMuted,
              ),
            ),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }

    final fallback = data.isOnline
        ? context.l10n.connectivityAllChangesSynced
        : context.l10n.connectivityChangesSavedLocally;

    return Text(
      fallback,
      style: typography.body.xs.copyWith(color: tokens.inkMuted),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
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
      icon: data.isManualOffline ? FLucideIcons.wifi : FLucideIcons.cloudOff,
      label: data.isManualOffline
          ? l10n.connectivityGoOnline
          : l10n.connectivityWorkOffline,
      backgroundColor: data.isManualOffline ? tokens.surface : tokens.coralSoft,
      foregroundColor: data.isManualOffline ? tokens.tealDeep : tokens.crimson,
      onPress: onToggleOffline,
    );

    final syncButton = _CardActionButton(
      key: const Key('sync_now_button'),
      icon: FLucideIcons.refreshCw,
      label: data.isSyncing
          ? l10n.connectivitySyncing
          : l10n.connectivitySyncNow,
      backgroundColor: data.isOnline && !data.isSyncing
          ? tokens.primarySoft
          : tokens.surface,
      foregroundColor: data.isSyncing ? tokens.inkMuted : tokens.tealDeep,
      onPress: data.isSyncing ? null : onSyncNow,
    );

    final conflictCount = data.conflictCount;
    final tooltipText = conflictCount > 0
        ? l10n.connectivitySyncQueueWithConflicts(conflictCount)
        : l10n.connectivitySyncQueue;

    final queueButton = FTooltip(
      tipBuilder: (context, _) => Text(tooltipText),
      child: Semantics(
        button: true,
        label: conflictCount > 0
            ? l10n.connectivityOpenSyncQueueWithConflicts(conflictCount)
            : l10n.connectivityOpenSyncQueue,
        child: FTappable(
          key: const Key('sync_queue_button'),
          onPress: onOpenSyncQueue,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(tokens.inputRadius),
                  border: Border.all(color: tokens.borderColor, width: 1.25),
                ),
                alignment: Alignment.center,
                child: Icon(
                  FLucideIcons.listChecks,
                  size: 20,
                  color: tokens.ink,
                  shadows: [Shadow(color: tokens.ink, blurRadius: 0.5)],
                ),
              ),
              if (conflictCount > 0)
                Positioned(
                  top: -5,
                  right: -5,
                  child: _ConflictBadge(count: conflictCount),
                ),
            ],
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        syncButton,
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: toggleButton),
            const SizedBox(width: 8),
            queueButton,
          ],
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
    final label = count > 99 ? '99+' : '$count';

    return Container(
      key: const Key('sync_conflict_badge'),
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.coral,
        borderRadius: BorderRadius.circular(tokens.badgeRadius),
        border: Border.all(color: tokens.borderColor, width: 1.25),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: AppTheme.monoTextStyle(
          context,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: tokens.onCoral,
        ),
      ),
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

    return FTappable(
      onPress: onPress,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          border: Border.all(color: tokens.borderColor, width: 1.25),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 18,
              color: foregroundColor,
              shadows: [Shadow(color: foregroundColor, blurRadius: 0.5)],
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.sm.copyWith(
                  color: foregroundColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
