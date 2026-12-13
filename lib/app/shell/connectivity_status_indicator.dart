import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/auth/session_provider.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/sync/offline_read_helper.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_state.dart';

/// Displays the current connectivity mode and lets Staff toggle "Work Offline".
///
/// Adapts between a compact top bar (`compact: true`) for narrow viewports
/// (< 600 px) and a sidebar card (`compact: false`) for wider viewports.
class ConnectivityStatusIndicator extends ConsumerWidget {
  const ConnectivityStatusIndicator({super.key, required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityProvider);
    final syncState = ref.watch(syncEngineProvider);
    final session = ref.watch(sessionProvider);
    final isOfflineSession =
        session is SessionAuthenticated && session.isOfflineSession;
    final servingCached = ref.watch(servingCachedDataProvider);
    final cachedFetchedAt = ref.watch(cachedDataFetchedAtProvider);
    final isSyncing = syncState.status == SyncStatus.syncing;
    final mode = connectivity.mode;
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final baseStyle = DefaultTextStyle.of(context).style;
    final cachedLabel = cachedFetchedAt != null
        ? 'Viewing cached data (${cachedFetchedAt.hour.toString().padLeft(2, '0')}:${cachedFetchedAt.minute.toString().padLeft(2, '0')})'
        : 'Viewing cached data';
    final badgeRadius = BorderRadius.circular(tokens.badgeRadius);
    final cardRadius = BorderRadius.circular(tokens.innerRadius);

    final (label, icon, accentColor) = switch (mode) {
      ConnectivityMode.online => ('Online', FLucideIcons.wifi, colors.primary),
      ConnectivityMode.offlineAuto => (
        'Offline (No Signal)',
        FLucideIcons.wifiOff,
        colors.mutedForeground,
      ),
      ConnectivityMode.offlineManual => (
        'Offline Mode',
        FLucideIcons.cloudOff,
        colors.destructive,
      ),
    };

    final toggleLabel = connectivity.isManualOffline
        ? 'Go Online'
        : 'Work Offline';

    final pendingSuffix = syncState.pendingCount > 0
        ? ' · ${syncState.pendingCount} pending'
        : '';
    final syncedTime = syncState.lastSyncedAt;
    final syncedSuffix = syncedTime != null
        ? ' · Synced ${syncedTime.hour.toString().padLeft(2, '0')}:${syncedTime.minute.toString().padLeft(2, '0')}'
        : '';
    final statusText = '$label$pendingSuffix$syncedSuffix';

    void openSyncQueue() {
      GoRouter.maybeOf(context)?.push('/sync-conflicts');
    }

    if (compact) {
      return Container(
        key: const Key('connectivity_status_bar'),
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Icon(icon, size: 16, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statusText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: baseStyle.copyWith(
                          color: colors.foreground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isOfflineSession || servingCached)
                        Text(
                          [
                            if (isOfflineSession) 'Offline Session',
                            if (servingCached) cachedLabel,
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: (constraints.maxWidth - 40).clamp(0.0, 260.0),
                  ),
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FTappable(
                        key: const Key('work_offline_toggle'),
                        onPress: () => ref
                            .read(connectivityProvider.notifier)
                            .toggleManualOffline(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: connectivity.isManualOffline
                                    ? accentColor.withValues(alpha: 0.14)
                                    : colors.secondary,
                                borderRadius: badgeRadius,
                                border: Border.all(
                                  color: connectivity.isManualOffline
                                      ? accentColor
                                      : colors.border,
                                ),
                              ),
                              child: Text(
                                toggleLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: baseStyle.copyWith(
                                  color: connectivity.isManualOffline
                                      ? accentColor
                                      : colors.foreground,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      FTappable(
                        key: const Key('sync_now_button'),
                        onPress: isSyncing
                            ? null
                            : () => ref
                                  .read(syncEngineProvider.notifier)
                                  .syncNow(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Center(
                            widthFactor: 1,
                            heightFactor: 1,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Text(
                                isSyncing ? 'Syncing...' : 'Sync Now',
                                style: baseStyle.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        button: true,
                        label: 'Open Sync & Conflicts queue',
                        child: FTappable(
                          key: const Key('sync_queue_button'),
                          onPress: openSyncQueue,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Icon(
                              FLucideIcons.listChecks,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('connectivity_status_card'),
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondary.withValues(alpha: 0.5),
        borderRadius: cardRadius,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: baseStyle.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (isOfflineSession || servingCached) ...[
            const SizedBox(height: 6),
            Text(
              [
                if (isOfflineSession) 'Offline Session',
                if (servingCached) cachedLabel,
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
          ],
          const SizedBox(height: 8),
          FTappable(
            key: const Key('work_offline_toggle'),
            onPress: () =>
                ref.read(connectivityProvider.notifier).toggleManualOffline(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: connectivity.isManualOffline
                    ? accentColor.withValues(alpha: 0.14)
                    : colors.background,
                borderRadius: badgeRadius,
                border: Border.all(
                  color: connectivity.isManualOffline
                      ? accentColor
                      : colors.border,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                toggleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(
                  color: connectivity.isManualOffline
                      ? accentColor
                      : colors.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FTappable(
            key: const Key('sync_now_button'),
            onPress: isSyncing
                ? null
                : () => ref.read(syncEngineProvider.notifier).syncNow(),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: badgeRadius,
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Text(
                isSyncing ? 'Syncing...' : 'Sync Now',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FTappable(
            key: const Key('sync_queue_button'),
            onPress: openSyncQueue,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: badgeRadius,
                border: Border.all(color: colors.border),
              ),
              alignment: Alignment.center,
              child: Text(
                'Sync & Conflicts',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(
                  color: colors.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
