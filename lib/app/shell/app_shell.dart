import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/breakpoints.dart';
import '../../shared/widgets/appearance_switcher.dart';
import '../../shared/widgets/brand_mark.dart';
import '../theme.dart';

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
    final tokens = context.visualTokens;

    if (windowSize == WindowSize.compact) {
      return Scaffold(
        body: navigationShell,
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.isSoft ? tokens.surfaceGlass : tokens.surface,
            border: Border(
              top: BorderSide(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
            ),
          ),
          child: NavigationBar(
            selectedIndex: navigationShell.currentIndex,
            onDestinationSelected: _onDestinationSelected,
            backgroundColor: Colors.transparent,
            elevation: 0,
            destinations: [
              for (final dest in appDestinations)
                NavigationDestination(
                  icon: dest.icon,
                  selectedIcon: dest.selectedIcon,
                  label: dest.label,
                ),
            ],
          ),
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
            trailing: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: CompactAppearanceButton(iconOnly: !isExtended),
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
