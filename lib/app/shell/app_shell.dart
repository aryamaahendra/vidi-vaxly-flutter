import 'package:material_ui/material_ui.dart' show Material, MaterialType;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/breakpoints.dart';
import '../../shared/providers/overdue_badge_provider.dart';
import '../../shared/widgets/brand_mark.dart';

/// Specification of a top-level navigation destination in the adaptive shell.
class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;
}

/// The single source of truth for the 5 clinical app destinations.
const List<AppDestination> appDestinations = [
  AppDestination(label: 'Dashboard', icon: FLucideIcons.home, route: '/home'),
  AppDestination(label: 'Scanner', icon: FLucideIcons.qrCode, route: '/scan'),
  AppDestination(
    label: 'Children',
    icon: FLucideIcons.users,
    route: '/children',
  ),
  AppDestination(
    label: 'Overdue',
    icon: FLucideIcons.alertCircle,
    route: '/overdue',
  ),
  AppDestination(label: 'Profile', icon: FLucideIcons.user, route: '/profile'),
];

/// 2-state adaptive application shell switching between [FBottomNavigationBar]
/// (< 600 logical px) and [FSidebar] (>= 600 logical px).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final overdueCount = ref.watch(overdueBadgeCountProvider).value ?? 0;
    final currentIndex = navigationShell.currentIndex;

    // TODO(issue-13): remove temporary Material transparency bridge once all screens migrate to Forui.
    final shellChild = Material(
      type: MaterialType.transparency,
      child: navigationShell,
    );

    if (width < Breakpoints.medium) {
      return FScaffold(
        childPad: false,
        footer: FBottomNavigationBar(
          index: currentIndex,
          onChange: _onDestinationSelected,
          children: [
            for (var i = 0; i < appDestinations.length; i++)
              FBottomNavigationBarItem(
                icon: _DestinationIcon(
                  icon: appDestinations[i].icon,
                  badgeCount: appDestinations[i].route == '/overdue'
                      ? overdueCount
                      : 0,
                ),
                label: Text(appDestinations[i].label),
              ),
          ],
        ),
        child: shellChild,
      );
    }

    return FScaffold(
      childPad: false,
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
                    icon: appDestinations[i].icon,
                    badgeCount: appDestinations[i].route == '/overdue'
                        ? overdueCount
                        : 0,
                  ),
                  label: Text(appDestinations[i].label),
                  selected: currentIndex == i,
                  onPress: () => _onDestinationSelected(i),
                ),
            ],
          ),
        ],
      ),
      child: shellChild,
    );
  }
}

class _DestinationIcon extends StatelessWidget {
  const _DestinationIcon({required this.icon, required this.badgeCount});

  final IconData icon;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    if (badgeCount <= 0) {
      return Icon(icon);
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon),
        Positioned(
          right: -10,
          top: -6,
          child: FBadge(
            variant: .destructive,
            style: .delta(
              padding: .value(
                const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              ),
            ),
            child: Text('$badgeCount'),
          ),
        ),
      ],
    );
  }
}
