import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/breakpoints.dart';
import '../../shared/providers/overdue_badge_provider.dart';
import '../../shared/widgets/brand_mark.dart';
import '../theme.dart';
import 'raised_clean_bottom_nav.dart';

/// Specification of a top-level navigation destination in the adaptive shell.
class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.route,
  });

  final String label;
  final Widget icon;
  final Widget selectedIcon;
  final String route;
}

/// The single source of truth for the 5 clinical app destinations.
const List<AppDestination> appDestinations = [
  AppDestination(
    label: 'Dashboard',
    icon: Icon(Icons.home_outlined),
    selectedIcon: Icon(Icons.home_rounded),
    route: '/home',
  ),
  AppDestination(
    label: 'Scanner',
    icon: Icon(Icons.qr_code_scanner_outlined),
    selectedIcon: Icon(Icons.qr_code_scanner_rounded),
    route: '/scan',
  ),
  AppDestination(
    label: 'Children',
    icon: Icon(Icons.child_care_outlined),
    selectedIcon: Icon(Icons.child_care_rounded),
    route: '/children',
  ),
  AppDestination(
    label: 'Overdue',
    icon: Icon(Icons.assignment_late_outlined),
    selectedIcon: Icon(Icons.assignment_late_rounded),
    route: '/overdue',
  ),
  AppDestination(
    label: 'Profile',
    icon: Icon(Icons.person_outline),
    selectedIcon: Icon(Icons.person_rounded),
    route: '/profile',
  ),
];

/// Adaptive application shell switching between [RaisedCleanBottomNav] and a [NavigationRail].
///
/// Layout behaviors based on screen width:
/// - compact (< 600px): Raised Dock + Clean Fill bottom bar ([RaisedCleanBottomNav]).
/// - medium (600 - 839px): Left [NavigationRail] with labels shown when selected.
/// - expanded and up (>= 840px): Left [NavigationRail] with `extended: true` (labels always visible).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  /// Maps router branch index (0: home, 1: scan, 2: children, 3: overdue, 4: profile)
  /// to the Raised Dock visual tab order (Home, Children, Scan, Overdue, Profile).
  NavTab _branchToNavTab(int branchIndex) {
    return switch (branchIndex) {
      0 => NavTab.home,
      1 => NavTab.scan,
      2 => NavTab.children,
      3 => NavTab.overdue,
      4 => NavTab.profile,
      _ => NavTab.home,
    };
  }

  int _navTabToBranch(NavTab tab) {
    return switch (tab) {
      NavTab.home => 0,
      NavTab.scan => 1,
      NavTab.children => 2,
      NavTab.overdue => 3,
      NavTab.profile => 4,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Uses MediaQuery.sizeOf(context).width via context.windowSize
    final windowSize = context.windowSize;
    final tokens = context.visualTokens;

    if (windowSize == WindowSize.compact) {
      final overdueCount = ref.watch(overdueBadgeCountProvider).value ?? 0;

      return Scaffold(
        extendBody: true,
        body: navigationShell,
        bottomNavigationBar: RaisedCleanBottomNav(
          currentTab: _branchToNavTab(navigationShell.currentIndex),
          overdueCount: overdueCount,
          onSelect: (tab) => _onDestinationSelected(_navTabToBranch(tab)),
        ),
      );
    }

    final isExtended = context.isExpandedUp;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            extended: isExtended,
            backgroundColor: tokens.surface,
            labelType: isExtended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.selected,
            leading: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isExtended ? 16 : 8,
                vertical: 12,
              ),
              child: isExtended
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const BrandMark(size: 32),
                        const SizedBox(width: 10),
                        Text(
                          'Vidi-Vaxly',
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    )
                  : const BrandMark(size: 32),
            ),
            destinations: [
              for (final dest in appDestinations)
                NavigationRailDestination(
                  icon: dest.icon,
                  selectedIcon: dest.selectedIcon,
                  label: Text(dest.label),
                ),
            ],
          ),
          VerticalDivider(
            thickness: tokens.borderWidth,
            width: tokens.borderWidth,
            color: tokens.borderColor,
          ),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
