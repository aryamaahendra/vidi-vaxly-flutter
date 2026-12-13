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
    final servingCached = ref.watch(servingCachedDataProvider);
    final cachedFetchedAt = ref.watch(cachedDataFetchedAtProvider);

    final viewData = _ConnectivityViewData.from(
      context: context,
      connectivity: connectivity,
      syncState: syncState,
      isOfflineSession:
          session is SessionAuthenticated && session.isOfflineSession,
      servingCached: servingCached,
      cachedFetchedAt: cachedFetchedAt,
    );

    void onToggleOffline() =>
        ref.read(connectivityProvider.notifier).toggleManualOffline();
    void onSyncNow() => ref.read(syncEngineProvider.notifier).syncNow();
    void onOpenSyncQueue() =>
        GoRouter.maybeOf(context)?.push('/sync-conflicts');

    if (compact) {
      return _CompactConnectivityBar(
        data: viewData,
        onToggleOffline: onToggleOffline,
        onSyncNow: onSyncNow,
        onOpenSyncQueue: onOpenSyncQueue,
      );
    }

    return _SidebarConnectivityCard(
      data: viewData,
      onToggleOffline: onToggleOffline,
      onSyncNow: onSyncNow,
      onOpenSyncQueue: onOpenSyncQueue,
    );
  }
}

class _ConnectivityViewData {
  const _ConnectivityViewData({
    required this.label,
    required this.pendingSuffix,
    required this.syncedTimestamp,
    required this.icon,
    required this.accentColor,
    required this.isManualOffline,
    required this.isSyncing,
    required this.isOfflineSession,
    required this.servingCached,
    required this.cachedTimestamp,
  });

  final String label;
  final String pendingSuffix;
  final String? syncedTimestamp;
  final IconData icon;
  final Color accentColor;
  final bool isManualOffline;
  final bool isSyncing;
  final bool isOfflineSession;
  final bool servingCached;
  final String? cachedTimestamp;

  String get toggleLabel => isManualOffline ? 'Go Online' : 'Work Offline';
  bool get hasSecondaryMeta => isOfflineSession || servingCached;

  static String _formatHm(DateTime dt) =>
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  factory _ConnectivityViewData.from({
    required BuildContext context,
    required ConnectivityState connectivity,
    required SyncEngineState syncState,
    required bool isOfflineSession,
    required bool servingCached,
    required DateTime? cachedFetchedAt,
  }) {
    final tokens = context.visualTokens;
    final (label, icon, accentColor) = switch (connectivity.mode) {
      ConnectivityMode.online => ('Online', FLucideIcons.wifi, tokens.tealDeep),
      ConnectivityMode.offlineAuto => (
        'Offline (No Signal)',
        FLucideIcons.wifiOff,
        tokens.inkMuted,
      ),
      ConnectivityMode.offlineManual => (
        'Offline Mode',
        FLucideIcons.cloudOff,
        tokens.crimson,
      ),
    };

    return _ConnectivityViewData(
      label: label,
      pendingSuffix: syncState.pendingCount > 0
          ? ' · ${syncState.pendingCount} pending'
          : '',
      syncedTimestamp: syncState.lastSyncedAt != null
          ? _formatHm(syncState.lastSyncedAt!)
          : null,
      icon: icon,
      accentColor: accentColor,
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

class _StatusHeadline extends StatelessWidget {
  const _StatusHeadline({required this.data, required this.maxLines});

  final _ConnectivityViewData data;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final baseStyle = DefaultTextStyle.of(context).style
        .copyWith(color: tokens.ink, fontWeight: FontWeight.w600);
    final monoStyle = AppTheme.monoTextStyle(
      context,
      fontSize: baseStyle.fontSize ?? 12,
      fontWeight: FontWeight.w600,
      color: tokens.inkMuted,
    );

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          TextSpan(text: '${data.label}${data.pendingSuffix}'),
          if (data.syncedTimestamp != null)
            TextSpan(
              text: ' · Synced ${data.syncedTimestamp}',
              style: monoStyle,
            ),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _SecondaryMetaText extends StatelessWidget {
  const _SecondaryMetaText({required this.data, required this.compact});

  final _ConnectivityViewData data;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final bodyStyle = (compact ? typography.body.xs : typography.body.sm)
        .copyWith(color: tokens.inkMuted);
    final monoStyle = AppTheme.monoTextStyle(
      context,
      fontSize: bodyStyle.fontSize ?? (compact ? 11 : 12),
      color: tokens.inkMuted,
    );

    return Text.rich(
      TextSpan(
        style: bodyStyle,
        children: [
          if (data.isOfflineSession) const TextSpan(text: 'Offline Session'),
          if (data.isOfflineSession && data.servingCached)
            const TextSpan(text: ' · '),
          if (data.servingCached) const TextSpan(text: 'Viewing cached data'),
          if (data.servingCached && data.cachedTimestamp != null)
            TextSpan(text: ' (${data.cachedTimestamp})', style: monoStyle),
        ],
      ),
      maxLines: compact ? 1 : 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _CompactConnectivityBar extends StatelessWidget {
  const _CompactConnectivityBar({
    required this.data,
    required this.onToggleOffline,
    required this.onSyncNow,
    required this.onOpenSyncQueue,
  });

  final _ConnectivityViewData data;
  final VoidCallback onToggleOffline;
  final VoidCallback onSyncNow;
  final VoidCallback onOpenSyncQueue;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final baseStyle = DefaultTextStyle.of(context).style;
    final badgeRadius = BorderRadius.circular(tokens.badgeRadius);

    return Container(
      key: const Key('connectivity_status_bar'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.divider)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Icon(data.icon, size: 16, color: data.accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StatusHeadline(data: data, maxLines: 1),
                    if (data.hasSecondaryMeta)
                      _SecondaryMetaText(data: data, compact: true),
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
                      onPress: onToggleOffline,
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
                              color: data.isManualOffline
                                  ? tokens.coralSoft
                                  : tokens.paperAlt,
                              borderRadius: badgeRadius,
                              border: Border.all(
                                color: data.isManualOffline
                                    ? tokens.dangerBorder
                                    : tokens.borderColor,
                              ),
                            ),
                            child: Text(
                              data.toggleLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: baseStyle.copyWith(
                                color: data.isManualOffline
                                    ? tokens.crimson
                                    : tokens.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    FTappable(
                      key: const Key('sync_now_button'),
                      onPress: data.isSyncing ? null : onSyncNow,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              data.isSyncing ? 'Syncing...' : 'Sync Now',
                              style: baseStyle.copyWith(
                                color: tokens.tealDeep,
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
                        onPress: onOpenSyncQueue,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          child: Icon(
                            FLucideIcons.listChecks,
                            size: 18,
                            color: tokens.inkMuted,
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
}

class _SidebarConnectivityCard extends StatelessWidget {
  const _SidebarConnectivityCard({
    required this.data,
    required this.onToggleOffline,
    required this.onSyncNow,
    required this.onOpenSyncQueue,
  });

  final _ConnectivityViewData data;
  final VoidCallback onToggleOffline;
  final VoidCallback onSyncNow;
  final VoidCallback onOpenSyncQueue;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final baseStyle = DefaultTextStyle.of(context).style;
    final badgeRadius = BorderRadius.circular(tokens.badgeRadius);
    final cardRadius = BorderRadius.circular(tokens.innerRadius);

    return Container(
      key: const Key('connectivity_status_card'),
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: cardRadius,
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(data.icon, size: 16, color: data.accentColor),
              const SizedBox(width: 8),
              Expanded(child: _StatusHeadline(data: data, maxLines: 2)),
            ],
          ),
          if (data.hasSecondaryMeta) ...[
            const SizedBox(height: 6),
            _SecondaryMetaText(data: data, compact: false),
          ],
          const SizedBox(height: 8),
          FTappable(
            key: const Key('work_offline_toggle'),
            onPress: onToggleOffline,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: data.isManualOffline ? tokens.coralSoft : tokens.surface,
                borderRadius: badgeRadius,
                border: Border.all(
                  color: data.isManualOffline
                      ? tokens.dangerBorder
                      : tokens.borderColor,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                data.toggleLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(
                  color: data.isManualOffline ? tokens.crimson : tokens.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FTappable(
            key: const Key('sync_now_button'),
            onPress: data.isSyncing ? null : onSyncNow,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: badgeRadius,
                border: Border.all(color: tokens.borderColor),
              ),
              alignment: Alignment.center,
              child: Text(
                data.isSyncing ? 'Syncing...' : 'Sync Now',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(
                  color: tokens.tealDeep,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          FTappable(
            key: const Key('sync_queue_button'),
            onPress: onOpenSyncQueue,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: badgeRadius,
                border: Border.all(color: tokens.borderColor),
              ),
              alignment: Alignment.center,
              child: Text(
                'Sync & Conflicts',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baseStyle.copyWith(
                  color: tokens.ink,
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
