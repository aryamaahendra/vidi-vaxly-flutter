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
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/app_confirm_dialog.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import 'home_connectivity_controls.dart';

/// Merged B2 dashboard header card combining user info, connectivity status pill,
/// sync freshness, and a labeled utility bar (`Sync`, `Offline`/`Go Online`, `Queue`).
///
/// Placed outside `dashboardAsync.when(...)` on [HomePage] so users can leave
/// manual offline mode even when dashboard reads fail. When [onProfileTap] is
/// omitted (e.g. standalone connectivity tests), renders only the connectivity view.
class HomeConnectivityCard extends ConsumerWidget {
  const HomeConnectivityCard({
    super.key,
    this.user,
    this.onProfileTap,
    this.onRefresh,
  });

  final CurrentUser? user;
  final VoidCallback? onProfileTap;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(connectivityProvider);
    final syncState = ref.watch(syncEngineProvider);
    final session = ref.watch(sessionProvider);
    final servingCached = ref.watch(servingCachedDataProvider);
    final cachedFetchedAt = ref.watch(cachedDataFetchedAtProvider);

    final data = ConnectivityCardData.from(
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

      await ref.read(syncEngineProvider.notifier).syncNow(bypassBackoff: true);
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
      } else if (after.pendingCount > 0) {
        showFToast(
          context: context,
          title: LocalizedText(
            (l10n) => l10n.connectivitySyncIncomplete(after.pendingCount),
          ),
          icon: const Icon(RemixIcons.time_line),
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
    final showUserHeader = onProfileTap != null;

    final topSection = showUserHeader
        ? _MergedUserRow(
            user: user,
            data: data,
            onProfileTap: onProfileTap!,
            onRefresh: onRefresh,
          )
        : _StandaloneStatusRow(data: data);

    final bottomSection = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _SyncStatusLine(data: data),
        const SizedBox(height: 10),
        ConnectivityActionControls(
          data: data,
          onToggleOffline: onToggleOffline,
          onSyncNow: onSyncNow,
          onOpenSyncQueue: onOpenSyncQueue,
        ),
      ],
    );

    return AppSurfaceCard(
      key: const Key('home_connectivity_card'),
      color: data.cardBackground,
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(1.0);
          final isWide = constraints.maxWidth >= 700 * textScale;

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 5, child: topSection),
                const SizedBox(width: 16),
                SizedBox(
                  height: 52,
                  child: FDivider(
                    axis: Axis.vertical,
                    style: .delta(
                      color: tokens.divider,
                      width: 1,
                      padding: .value(EdgeInsets.zero),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(flex: 6, child: bottomSection),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              topSection,
              const SizedBox(height: 12),
              FDivider(
                style: .delta(
                  color: tokens.divider,
                  width: 1,
                  padding: .value(EdgeInsets.zero),
                ),
              ),
              const SizedBox(height: 10),
              bottomSection,
            ],
          );
        },
      ),
    );
  }
}

class _MergedUserRow extends StatelessWidget {
  const _MergedUserRow({
    required this.user,
    required this.data,
    required this.onProfileTap,
    required this.onRefresh,
  });

  final CurrentUser? user;
  final ConnectivityCardData data;
  final VoidCallback onProfileTap;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final info = _UserHeaderInfo.fromUser(user, l10n);

    final profileTap = FTappable(
      key: const Key('home_user_header_profile_tap'),
      onPress: onProfileTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
        child: Row(
          children: [
            InitialsAvatar(
              name: info.name,
              seed: info.seed,
              size: 40,
              borderRadius: 12,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.homeUserGreeting(info.name),
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: 15,
                      color: tokens.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${info.roleLabel} · ${info.facilityLabel}',
                    style: typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final statusControls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: ConnectivityStatusPill(data: data)),
        if (onRefresh != null) ...[
          const SizedBox(width: 6),
          FTooltip(
            tipBuilder: (context, _) => Text(l10n.homeRefreshDashboardTooltip),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              child: FButton.icon(
                key: const Key('dashboard_refresh_button'),
                variant: .ghost,
                size: .sm,
                semanticsLabel: l10n.homeRefreshDashboardTooltip,
                onPress: onRefresh,
                child: const Icon(RemixIcons.refresh_line, size: 17),
              ),
            ),
          ),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        if (constraints.maxWidth < 340 * textScale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [profileTap, const SizedBox(height: 8), statusControls],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: profileTap),
            const SizedBox(width: 8),
            Flexible(fit: FlexFit.loose, child: statusControls),
          ],
        );
      },
    );
  }
}

class _StandaloneStatusRow extends StatelessWidget {
  const _StandaloneStatusRow({required this.data});

  final ConnectivityCardData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: data.iconBackground,
              borderRadius: BorderRadius.circular(tokens.innerRadius),
              border: Border.all(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
            ),
            child: Icon(data.icon, size: 18, color: data.iconForeground),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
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
                ConnectivityPendingBadge(count: data.pendingCount),
            ],
          ),
        ),
      ],
    );
  }
}

class _SyncStatusLine extends StatelessWidget {
  const _SyncStatusLine({required this.data});

  final ConnectivityCardData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ConnectivitySyncSubtitle(data: data),
            if (data.pendingCount > 0)
              ConnectivityPendingBadge(count: data.pendingCount),
          ],
        ),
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
                  TextSpan(text: context.l10n.connectivityViewingCachedData),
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
    );
  }
}

class _UserHeaderInfo {
  const _UserHeaderInfo({
    required this.name,
    required this.seed,
    required this.roleLabel,
    required this.facilityLabel,
  });

  factory _UserHeaderInfo.fromUser(CurrentUser? user, AppLocalizations l10n) {
    if (user == null) {
      return _UserHeaderInfo(
        name: l10n.homeDefaultStaffName,
        seed: 'guest',
        roleLabel: l10n.homeRoleStaff,
        facilityLabel: l10n.homeNoFacilityAssigned,
      );
    }

    final roleLabel = switch (user.role) {
      UserRole.admin => l10n.homeRoleAdmin,
      UserRole.staff => l10n.homeRoleStaff,
      UserRole.guardian => l10n.homeRoleGuardian,
    };

    final facilityLabel = switch (user.facilities.length) {
      0 => l10n.homeNoFacilityAssigned,
      1 => user.facilities.first.name,
      final count => l10n.homeFacilitiesCount(count),
    };

    return _UserHeaderInfo(
      name: user.name,
      seed: user.id,
      roleLabel: roleLabel,
      facilityLabel: facilityLabel,
    );
  }

  final String name;
  final String seed;
  final String roleLabel;
  final String facilityLabel;
}
