import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/database/database_executor.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/l10n/localized_text.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_state.dart';
import '../../core/theme/app_visual_tokens.dart';
import '../../core/utils/breakpoints.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/providers/overdue_badge_provider.dart';
import '../../shared/widgets/brand_mark.dart';

/// Specification of a top-level navigation destination in the adaptive shell.
class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final String route;

  /// Returns the localized navigation label for this destination.
  String localizedLabel(AppLocalizations l10n) {
    return switch (route) {
      '/home' => l10n.navDashboard,
      '/scan' => l10n.navScanner,
      '/children' => l10n.navChildren,
      '/overdue' => l10n.navOverdue,
      '/profile' => l10n.navProfile,
      _ => label,
    };
  }
}

/// The single source of truth for the 5 clinical app destinations.
const List<AppDestination> appDestinations = [
  AppDestination(
    label: 'Dashboard',
    icon: RemixIcons.home_4_line,
    activeIcon: RemixIcons.home_4_fill,
    route: '/home',
  ),
  AppDestination(
    label: 'Scanner',
    icon: RemixIcons.qr_code_line,
    activeIcon: RemixIcons.qr_code_fill,
    route: '/scan',
  ),
  AppDestination(
    label: 'Children',
    icon: RemixIcons.group_line,
    activeIcon: RemixIcons.group_fill,
    route: '/children',
  ),
  AppDestination(
    label: 'Overdue',
    icon: RemixIcons.alert_line,
    activeIcon: RemixIcons.alert_fill,
    route: '/overdue',
  ),
  AppDestination(
    label: 'Profile',
    icon: RemixIcons.user_3_line,
    activeIcon: RemixIcons.user_3_fill,
    route: '/profile',
  ),
];

/// 2-state adaptive application shell switching between a floating icon dock
/// (< 600 logical px) and [FSidebar] (>= 600 logical px).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  void _onDestinationSelected(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _consumeDatabaseResetNotice();
    });
  }

  void _consumeDatabaseResetNotice() {
    if (!ref.read(databaseResetNoticeProvider)) return;
    ref.read(databaseResetNoticeProvider.notifier).clear();
    showFToast(
      context: context,
      title: LocalizedText((l10n) => l10n.shellDbResetNoticeTitle),
      description: LocalizedText((l10n) => l10n.shellDbResetNoticeBody),
      icon: const Icon(RemixIcons.information_line),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final overdueCount = ref.watch(overdueBadgeCountProvider).value ?? 0;
    final syncState = ref.watch(syncEngineProvider);
    final currentIndex = widget.navigationShell.currentIndex;

    ref.listen<bool>(databaseResetNoticeProvider, (prev, next) {
      if (next && context.mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _consumeDatabaseResetNotice();
        });
      }
    });

    ref.listen<SyncNotice?>(syncEngineProvider.select((s) => s.lastNotice), (
      prev,
      next,
    ) {
      if (next != null && next.id != prev?.id && context.mounted) {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.shellVisitAlreadyCommitted),
          description: LocalizedText(
            (l10n) => l10n.shellVisitAlreadyCommittedDesc,
          ),
        );
      }
    });

    final conflictBanner = syncState.conflictCount > 0
        ? _SyncConflictBanner(
            conflictCount: syncState.conflictCount,
            onTap: () => context.push('/sync-conflicts'),
          )
        : null;

    final shellChild = widget.navigationShell;

    if (width < Breakpoints.medium) {
      return FScaffold(
        childPad: false,
        // Let each child screen's FScaffold handle keyboard insets once;
        // FScaffold doesn't consume viewInsets, so resizing here too would
        // double-inset the body and push the floating dock above the keyboard.
        resizeToAvoidBottomInset: false,
        child: Stack(
          children: [
            Column(
              children: [
                if (conflictBanner != null)
                  SafeArea(bottom: false, child: conflictBanner),
                Expanded(child: shellChild),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _FloatingDock(
                key: const Key('compact_floating_dock'),
                destinations: appDestinations,
                currentIndex: currentIndex,
                overdueCount: overdueCount,
                onSelect: _onDestinationSelected,
              ),
            ),
          ],
        ),
      );
    }

    return FScaffold(
      childPad: false,
      // Child screens own keyboard insets; see compact branch above.
      resizeToAvoidBottomInset: false,
      sidebar: FSidebar(
        header: const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: BrandMark(size: 32),
        ),
        children: [
          FSidebarGroup(
            children: [
              for (var i = 0; i < appDestinations.length; i++)
                FSidebarItem(
                  icon: _DestinationIcon(
                    icon: currentIndex == i
                        ? appDestinations[i].activeIcon
                        : appDestinations[i].icon,
                    badgeCount: appDestinations[i].route == '/overdue'
                        ? overdueCount
                        : 0,
                  ),
                  label: Text(appDestinations[i].localizedLabel(context.l10n)),
                  selected: currentIndex == i,
                  onPress: () => _onDestinationSelected(i),
                ),
            ],
          ),
        ],
      ),
      child: conflictBanner == null
          ? shellChild
          : Column(
              children: [
                conflictBanner,
                Expanded(child: shellChild),
              ],
            ),
    );
  }
}

class _FloatingDock extends StatelessWidget {
  const _FloatingDock({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.overdueCount,
    required this.onSelect,
  });

  final List<AppDestination> destinations;
  final int currentIndex;
  final int overdueCount;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final tokens = context.visualTokens;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: colors.background,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colors.border,
                width: tokens.borderWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 4,
              children: [
                for (var i = 0; i < destinations.length; i++)
                  _FloatingDockItem(
                    destination: destinations[i],
                    selected: currentIndex == i,
                    badgeCount: destinations[i].route == '/overdue'
                        ? overdueCount
                        : 0,
                    onPress: () => onSelect(i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingDockItem extends StatelessWidget {
  const _FloatingDockItem({
    required this.destination,
    required this.selected,
    required this.badgeCount,
    required this.onPress,
  });

  final AppDestination destination;
  final bool selected;
  final int badgeCount;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final label = destination.localizedLabel(context.l10n);
    final semanticsLabel = badgeCount > 0 ? '$label ($badgeCount)' : label;

    return Semantics(
      label: semanticsLabel,
      button: true,
      selected: selected,
      child: FTappable(
        onPress: onPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            child: AnimatedContainer(
              duration: disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: selected ? colors.foreground : null,
                borderRadius: BorderRadius.circular(17),
              ),
              child: _DestinationIcon(
                icon: selected ? destination.activeIcon : destination.icon,
                color: selected ? colors.background : colors.mutedForeground,
                badgeCount: badgeCount,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DestinationIcon extends StatelessWidget {
  const _DestinationIcon({
    required this.icon,
    required this.badgeCount,
    this.color,
  });

  final IconData icon;
  final int badgeCount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (badgeCount <= 0) {
      return Icon(icon, color: color);
    }

    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final isCapped = badgeCount > 99;
    final badgeLabel = isCapped ? '99+' : '$badgeCount';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: color),
        PositionedDirectional(
          end: isCapped ? -12 : -8,
          bottom: -5,
          child: FBadge(
            variant: .destructive,
            style: .delta(
              decoration: .value(
                BoxDecoration(
                  color: colors.destructive,
                  shape: isCapped ? BoxShape.rectangle : BoxShape.circle,
                  borderRadius: isCapped ? BorderRadius.circular(999) : null,
                ),
              ),
              labelTextStyle: .value(
                typography.body.xs3.copyWith(
                  color: colors.destructiveForeground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              padding: .value(
                isCapped
                    ? const EdgeInsets.symmetric(horizontal: 5, vertical: 3)
                    : const EdgeInsets.all(4),
              ),
            ),
            child: Text(badgeLabel),
          ),
        ),
      ],
    );
  }
}

class _SyncConflictBanner extends StatelessWidget {
  const _SyncConflictBanner({required this.conflictCount, required this.onTap});

  final int conflictCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final label = l10n.shellSyncConflictsBanner(conflictCount);

    return Semantics(
      liveRegion: true,
      button: true,
      label: label,
      child: FTappable(
        key: const Key('sync_conflict_banner'),
        onPress: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: tokens.coralSoft,
            border: Border(bottom: BorderSide(color: tokens.crimson, width: 1)),
          ),
          child: Row(
            children: [
              Icon(RemixIcons.alert_line, size: 16, color: tokens.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.sm.copyWith(
                    color: tokens.crimson,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.shellSyncConflictsReview,
                style: typography.body.sm.copyWith(
                  color: tokens.crimson,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                RemixIcons.arrow_right_s_line,
                size: 16,
                color: tokens.crimson,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
