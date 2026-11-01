import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/breakpoints.dart';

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

/// Adaptive application shell switching between a bottom [NavigationBar] and a [NavigationRail].
///
/// Layout behaviors based on screen width:
/// - compact (< 600px): Bottom [NavigationBar].
/// - medium (600 - 839px): Left [NavigationRail] with labels shown when selected.
/// - expanded and up (>= 840px): Left [NavigationRail] with `extended: true` (labels always visible).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onDestinationSelected(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Uses MediaQuery.sizeOf(context).width via context.windowSize
    final windowSize = context.windowSize;

    if (windowSize == WindowSize.compact) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onDestinationSelected,
          destinations: [
            for (final dest in appDestinations)
              NavigationDestination(
                icon: dest.icon,
                selectedIcon: dest.selectedIcon,
                label: dest.label,
              ),
          ],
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
            labelType: isExtended
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.selected,
            destinations: [
              for (final dest in appDestinations)
                NavigationRailDestination(
                  icon: dest.icon,
                  selectedIcon: dest.selectedIcon,
                  label: Text(dest.label),
                ),
            ],
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: navigationShell),
        ],
      ),
    );
  }
}
