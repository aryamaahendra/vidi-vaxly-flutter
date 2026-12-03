import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Top-level tabs in the Raised Dock + Clean Fill bottom navigation bar.
enum NavTab { home, children, scan, overdue, profile }

class _SideNavItemConfig {
  const _SideNavItemConfig({
    required this.tab,
    required this.label,
    required this.outlineIcon,
    required this.filledIcon,
  });

  final NavTab tab;
  final String label;
  final IconData outlineIcon;
  final IconData filledIcon;
}

/// Raised Dock + Clean Fill bottom navigation bar for compact screens.
///
/// Uses a total hit-testable height of `barHeight + fabProtrusion + bottomInset`
/// so taps on the protruding top half of the center Scan button are never clipped.
class RaisedCleanBottomNav extends StatelessWidget {
  const RaisedCleanBottomNav({
    super.key,
    required this.currentTab,
    required this.onSelect,
    this.overdueCount = 0,
  });

  final NavTab currentTab;
  final ValueChanged<NavTab> onSelect;
  final int overdueCount;

  static const double barHeight = 64;

  /// Extra top hit-box height above the 64px bar for the raised Scan button.
  static const double fabProtrusion = 18;

  static const _leftItems = [
    _SideNavItemConfig(
      tab: NavTab.home,
      label: 'Home',
      outlineIcon: Icons.home_outlined,
      filledIcon: Icons.home_rounded,
    ),
    _SideNavItemConfig(
      tab: NavTab.children,
      label: 'Children',
      outlineIcon: Icons.child_care_outlined,
      filledIcon: Icons.child_care_rounded,
    ),
  ];

  static const _rightItems = [
    _SideNavItemConfig(
      tab: NavTab.overdue,
      label: 'Overdue',
      outlineIcon: Icons.warning_amber_rounded,
      filledIcon: Icons.warning_rounded,
    ),
    _SideNavItemConfig(
      tab: NavTab.profile,
      label: 'Profile',
      outlineIcon: Icons.person_outline,
      filledIcon: Icons.person_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colors =
        theme.extension<RaisedNavColors>() ??
        (isDark ? RaisedNavColors.dark : RaisedNavColors.light);
    final tokens =
        theme.extension<AppVisualTokens>() ??
        AppVisualTokens.resolve(
          isDark ? ColorThemeId.obsidian : ColorThemeId.sage,
        );
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final totalBarHeight = barHeight + bottomInset;

    return SizedBox(
      height: totalBarHeight + fabProtrusion,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // 1. Translucent docked bar background (64px + bottom safe area)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: totalBarHeight,
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.barSurfaceGlass,
                    border: Border(
                      top: BorderSide(
                        color: tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 2. Side tabs aligned inside the 64px bar
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset,
            height: barHeight,
            child: Row(
              children: [
                ..._leftItems.map(
                  (item) => Expanded(
                    child: _CleanFillSideTab(
                      config: item,
                      isActive: currentTab == item.tab,
                      badgeCount: 0,
                      colors: colors,
                      onTap: () => _handleTap(item.tab),
                    ),
                  ),
                ),
                // Reserve middle 1/5th column for the elevated Scan button
                const Spacer(),
                ..._rightItems.map(
                  (item) => Expanded(
                    child: _CleanFillSideTab(
                      config: item,
                      isActive: currentTab == item.tab,
                      badgeCount: item.tab == NavTab.overdue ? overdueCount : 0,
                      colors: colors,
                      onTap: () => _handleTap(item.tab),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. Center Raised Primary Scanner Button (full hit area incl. top protrusion)
          Positioned(
            bottom: bottomInset + 22,
            child: _RaisedScanButton(
              isActive: currentTab == NavTab.scan,
              colors: colors,
              tokens: tokens,
              onTap: () => _handleTap(NavTab.scan),
            ),
          ),
        ],
      ),
    );
  }

  void _handleTap(NavTab tab) {
    HapticFeedback.selectionClick();
    onSelect(tab);
  }
}

/// Clean Fill active state: no background pill/box; swaps outline -> solid filled
/// icon with a subtle 1.06x scale and bold primary accent label.
class _CleanFillSideTab extends StatelessWidget {
  const _CleanFillSideTab({
    required this.config,
    required this.isActive,
    required this.badgeCount,
    required this.colors,
    required this.onTap,
  });

  final _SideNavItemConfig config;
  final bool isActive;
  final int badgeCount;
  final RaisedNavColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = isActive ? colors.activeText : colors.inactiveText;

    return Semantics(
      button: true,
      selected: isActive,
      label: badgeCount > 0
          ? '${config.label} ($badgeCount overdue)'
          : config.label,
      child: InkResponse(
        onTap: onTap,
        highlightShape: BoxShape.rectangle,
        splashColor: colors.primary.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: SizedBox(
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: isActive ? 1.06 : 1.0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 150),
                      child: Icon(
                        isActive ? config.filledIcon : config.outlineIcon,
                        key: ValueKey(isActive),
                        size: isActive ? 20 : 19,
                        color: tint,
                      ),
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -6,
                        right: -10,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.badgeBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$badgeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'monospace',
                              fontSize: 10,
                              height: 1,
                              fontWeight: FontWeight.w600,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                config.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  height: 1,
                  letterSpacing: -0.1,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: tint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RaisedScanButton extends StatelessWidget {
  const _RaisedScanButton({
    required this.isActive,
    required this.colors,
    required this.tokens,
    required this.onTap,
  });

  final bool isActive;
  final RaisedNavColors colors;
  final AppVisualTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: isActive,
      label: 'Scanner',
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: isActive ? 1.04 : 1.0,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: tokens.borderColor,
                width: tokens.borderWidth,
              ),
              boxShadow: [
                BoxShadow(
                  color: colors.primaryShadow,
                  blurRadius: colors.shadowBlurRadius,
                  offset: colors.shadowOffset,
                ),
              ],
            ),
            child: Icon(
              Icons.qr_code_scanner_rounded,
              size: 22,
              color: colorScheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
