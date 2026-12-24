import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/sync/sync_state.dart';
import '../../../../core/utils/date_utils.dart';

/// Resolved visual data for [HomeConnectivityCard].
class ConnectivityCardData {
  const ConnectivityCardData({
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

  factory ConnectivityCardData.from({
    required BuildContext context,
    required ConnectivityState connectivity,
    required SyncEngineState syncState,
    required bool isOfflineSession,
    required bool servingCached,
    required DateTime? cachedFetchedAt,
    DateTime? now,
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

    return ConnectivityCardData(
      label: label,
      icon: icon,
      iconBackground: iconBg,
      iconForeground: iconFg,
      cardBackground: cardBg,
      pendingCount: syncState.pendingCount,
      conflictCount: syncState.conflictCount,
      syncedTimestamp: syncState.lastSyncedAt != null
          ? formatRelativeTimestamp(
              syncState.lastSyncedAt!,
              l10n: l10n,
              now: now,
            )
          : null,
      isOnline: connectivity.mode == ConnectivityMode.online,
      isManualOffline: connectivity.isManualOffline,
      isSyncing: syncState.status == SyncStatus.syncing,
      isOfflineSession: isOfflineSession,
      servingCached: servingCached,
      cachedTimestamp: cachedFetchedAt != null
          ? formatRelativeTimestamp(cachedFetchedAt, l10n: l10n, now: now)
          : null,
      syncStatus: syncState.status,
      syncErrorMessage: syncState.errorMessage,
    );
  }
}

/// Compact pill badge showing online / offline connectivity status.
class ConnectivityStatusPill extends StatelessWidget {
  const ConnectivityStatusPill({super.key, required this.data});

  final ConnectivityCardData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: data.iconBackground,
        borderRadius: BorderRadius.circular(tokens.badgeRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(data.icon, size: 14, color: data.iconForeground),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              data.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.xs.copyWith(
                color: data.iconForeground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Status text line prioritizing active failures, paused auth, conflicts,
/// pending queue items, offline state, and last-synced timestamp.
class ConnectivitySyncSubtitle extends StatelessWidget {
  const ConnectivitySyncSubtitle({super.key, required this.data});

  final ConnectivityCardData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final baseStyle = typography.body.xs.copyWith(
      color: tokens.inkMuted,
      height: 1.4,
    );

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

/// Optional pending count badge shown next to sync status when items await sync.
class ConnectivityPendingBadge extends StatelessWidget {
  const ConnectivityPendingBadge({super.key, required this.count});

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

/// Labeled utility bar for B2: Sync (outline so Scan remains the sole primary
/// CTA on Home), Work Offline / Go Online, and Sync Queue icon button.
class ConnectivityActionControls extends StatelessWidget {
  const ConnectivityActionControls({
    super.key,
    required this.data,
    required this.onToggleOffline,
    required this.onSyncNow,
    required this.onOpenSyncQueue,
  });

  final ConnectivityCardData data;
  final VoidCallback onToggleOffline;
  final VoidCallback onSyncNow;
  final VoidCallback onOpenSyncQueue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;

    final syncButton = FButton(
      key: const Key('sync_now_button'),
      variant: .outline,
      size: .lg,
      prefix: const ExcludeSemantics(
        child: Icon(RemixIcons.refresh_line, size: 18),
      ),
      onPress: data.isSyncing ? null : onSyncNow,
      child: Flexible(
        child: Text(
          data.isSyncing ? l10n.connectivitySyncing : l10n.connectivitySyncNow,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ),
    );

    final toggleButton = FButton(
      key: const Key('work_offline_toggle'),
      variant: data.isManualOffline ? .outline : .destructive,
      size: .lg,
      prefix: ExcludeSemantics(
        child: Icon(
          data.isManualOffline
              ? RemixIcons.wifi_line
              : RemixIcons.cloud_off_line,
          size: 18,
        ),
      ),
      onPress: onToggleOffline,
      child: Flexible(
        child: Text(
          data.isManualOffline
              ? l10n.connectivityGoOnline
              : l10n.connectivityWorkOffline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        // Stack labeled buttons on narrow widths or large accessibility scales
        // so button labels stay readable without truncation or overflow.
        if (constraints.maxWidth < 290 * textScale) {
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

        return Row(
          children: [
            Expanded(child: syncButton),
            const SizedBox(width: 8),
            Expanded(child: toggleButton),
            const SizedBox(width: 8),
            queueButton,
          ],
        );
      },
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
