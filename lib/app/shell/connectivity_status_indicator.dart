import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../core/connectivity/connectivity_provider.dart';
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
    final isSyncing = syncState.status == SyncStatus.syncing;
    final mode = connectivity.mode;
    final colors = context.theme.colors;
    final baseStyle = DefaultTextStyle.of(context).style;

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

    if (compact) {
      return Container(
        key: const Key('connectivity_status_bar'),
        width: double.infinity,
        decoration: BoxDecoration(
          color: colors.background,
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              Icon(icon, size: 16, color: accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: baseStyle.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FTappable(
                key: const Key('work_offline_toggle'),
                onPress: () => ref
                    .read(connectivityProvider.notifier)
                    .toggleManualOffline(),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 36),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: connectivity.isManualOffline
                          ? accentColor.withValues(alpha: 0.14)
                          : colors.secondary,
                      borderRadius: BorderRadius.circular(8),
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
              const SizedBox(width: 8),
              FTappable(
                key: const Key('sync_now_button'),
                onPress: isSyncing
                    ? null
                    : () => ref.read(syncEngineProvider.notifier).syncNow(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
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
            ],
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
        borderRadius: BorderRadius.circular(10),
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
          const SizedBox(height: 8),
          FTappable(
            key: const Key('work_offline_toggle'),
            onPress: () =>
                ref.read(connectivityProvider.notifier).toggleManualOffline(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: connectivity.isManualOffline
                    ? accentColor.withValues(alpha: 0.14)
                    : colors.background,
                borderRadius: BorderRadius.circular(8),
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
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.background,
                borderRadius: BorderRadius.circular(8),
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
        ],
      ),
    );
  }
}
