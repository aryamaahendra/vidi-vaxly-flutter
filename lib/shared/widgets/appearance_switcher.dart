import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/theme/appearance_provider.dart';
import '../../core/utils/breakpoints.dart';

/// Compact trigger button that opens a quick UI Style & Color Theme switcher.
class CompactAppearanceButton extends ConsumerWidget {
  const CompactAppearanceButton({super.key, this.iconOnly = false});

  final bool iconOnly;

  void _openSwitcher(BuildContext context) {
    if (context.isCompact) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => const SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: _AppearanceQuickSheet(),
          ),
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: const Padding(
            padding: EdgeInsets.all(20),
            child: _AppearanceQuickSheet(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appearanceProvider);
    final tokens = context.visualTokens;
    final swatches = state.themeMeta.swatchesFor(state.variant);
    final borderRadius = BorderRadius.circular(
      tokens.isSoft ? 999 : tokens.buttonRadius,
    );

    return Tooltip(
      message: 'Customize style and color theme',
      child: Material(
        color: tokens.isSoft ? tokens.primarySoft : tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: tokens.isSoft
              ? BorderSide.none
              : BorderSide(
                  color: tokens.borderStrong,
                  width: tokens.borderWidth,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _openSwitcher(context),
          borderRadius: borderRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 40),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: iconOnly ? 10 : 12,
                vertical: 8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SplitSwatchDot(
                    canvasColor: swatches[0],
                    primaryColor: swatches[1],
                    size: 14,
                    borderColor: tokens.borderStrong,
                  ),
                  if (!iconOnly) ...[
                    const SizedBox(width: 6),
                    Text(
                      state.variant.shortName,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: tokens.isSoft
                            ? tokens.primarySoftText
                            : tokens.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(width: 6),
                  Icon(
                    Icons.palette_outlined,
                    size: 16,
                    color: tokens.isSoft ? tokens.primarySoftText : tokens.ink,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AppearanceQuickSheet extends ConsumerWidget {
  const _AppearanceQuickSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final tokens = context.visualTokens;
    final theme = Theme.of(context);

    final lightThemes = kColorThemes
        .where((t) => !t.isDark)
        .toList(growable: false);
    final sageDarkTheme = getColorThemeMeta(ColorThemeId.sageDark);
    final otherDarkThemes = kColorThemes
        .where((t) => t.isDark && t.id != ColorThemeId.sageDark)
        .toList(growable: false);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Appearance',
                  style: AppTheme.displayTextStyle(context, fontSize: 18),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Close',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'UI Style',
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens.inkMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < UiVariant.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _QuickStyleChip(
                    variant: UiVariant.values[i],
                    selected: state.variant == UiVariant.values[i],
                    onTap: () => notifier.setVariant(UiVariant.values[i]),
                  ),
                ),
              ],
            ],
          ),
          if (!state.isSoft) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Classic Corners',
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: tokens.inkMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${state.classicRadius.label} · ${state.classicRadius.cardPx}px',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < ClassicRadius.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _QuickRadiusChip(
                      profile: ClassicRadius.values[i],
                      selected: state.classicRadius == ClassicRadius.values[i],
                      onTap: () =>
                          notifier.setClassicRadius(ClassicRadius.values[i]),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 16),
          Divider(color: tokens.divider),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Color Theme',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                state.themeMeta.shortName,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _TwoColumnPairRow(
            items: lightThemes.sublist(0, 2),
            builder: (meta) => _QuickThemeChip(
              meta: meta,
              variant: state.variant,
              selected: state.colorTheme == meta.id,
              onTap: () => notifier.setColorTheme(meta.id),
            ),
          ),
          const SizedBox(height: 8),
          _TwoColumnPairRow(
            items: lightThemes.sublist(2, 4),
            builder: (meta) => _QuickThemeChip(
              meta: meta,
              variant: state.variant,
              selected: state.colorTheme == meta.id,
              onTap: () => notifier.setColorTheme(meta.id),
            ),
          ),
          const SizedBox(height: 8),
          _QuickThemeChip(
            meta: sageDarkTheme,
            variant: state.variant,
            selected: state.colorTheme == sageDarkTheme.id,
            onTap: () => notifier.setColorTheme(sageDarkTheme.id),
          ),
          const SizedBox(height: 8),
          _TwoColumnPairRow(
            items: otherDarkThemes,
            builder: (meta) => _QuickThemeChip(
              meta: meta,
              variant: state.variant,
              selected: state.colorTheme == meta.id,
              onTap: () => notifier.setColorTheme(meta.id),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStyleChip extends StatelessWidget {
  const _QuickStyleChip({
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final UiVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final radius = BorderRadius.circular(
      tokens.isSoft ? 12 : tokens.buttonRadius,
    );

    final Color bg;
    final Color fg;
    final BorderSide side;

    if (tokens.isSoft) {
      bg = selected ? tokens.primary : tokens.inputBg;
      fg = selected ? tokens.onPrimary : tokens.inkMuted;
      side = BorderSide.none;
    } else {
      bg = selected ? tokens.accent : tokens.surface;
      fg = selected ? tokens.onAccent : tokens.inkMuted;
      side = BorderSide(color: tokens.borderColor, width: tokens.borderWidth);
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: radius, side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Text(
            variant.label,
            style: Theme.of(context).textTheme.labelMedium
                ?.copyWith(color: fg, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _QuickRadiusChip extends StatelessWidget {
  const _QuickRadiusChip({
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final ClassicRadius profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final profileRadii = AppVisualTokens.classicRadiiFor(profile);
    final radius = BorderRadius.circular(profileRadii.button);
    final bg = selected ? tokens.accent : tokens.surface;
    final fg = selected ? tokens.onAccent : tokens.inkMuted;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: tokens.borderColor, width: tokens.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Text(
            profile.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: fg, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _QuickThemeChip extends StatelessWidget {
  const _QuickThemeChip({
    required this.meta,
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final ColorThemeMeta meta;
  final UiVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final swatches = meta.swatchesFor(variant);
    final radius = BorderRadius.circular(
      tokens.isSoft ? 12 : tokens.innerRadius,
    );

    final Color bg;
    final Color fg;
    final BorderSide side;

    if (tokens.isSoft) {
      bg = selected ? tokens.primarySoft : tokens.inputBg;
      fg = selected ? tokens.primarySoftText : tokens.ink;
      side = selected
          ? BorderSide(color: tokens.primary, width: 1.5)
          : BorderSide.none;
    } else {
      bg = selected ? tokens.primarySoft : tokens.surface;
      fg = tokens.ink;
      side = BorderSide(
        color: selected ? tokens.borderColor : tokens.divider,
        width: selected ? tokens.borderWidth : 1,
      );
    }

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(borderRadius: radius, side: side),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              _SplitSwatchDot(
                canvasColor: swatches[0],
                primaryColor: swatches[1],
                size: 16,
                borderColor: tokens.borderStrong,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  meta.shortName,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: fg, fontWeight: FontWeight.w700),
                ),
              ),
              if (meta.isDark)
                Icon(
                  Icons.dark_mode_outlined,
                  size: 14,
                  color: fg.withValues(alpha: 0.75),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full appearance settings section for the Profile screen with 2-column
/// Interface Style wireframe preview cards and the 7-theme 3-swatch palette grid.
class AppearanceSettingsSection extends ConsumerWidget {
  const AppearanceSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final tokens = context.visualTokens;
    final theme = Theme.of(context);

    final lightThemes = kColorThemes
        .where((t) => !t.isDark)
        .toList(growable: false);
    final sageDarkTheme = getColorThemeMeta(ColorThemeId.sageDark);
    final otherDarkThemes = kColorThemes
        .where((t) => t.isDark && t.id != ColorThemeId.sageDark)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Interface Style Selector
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Interface Style',
                overflow: TextOverflow.ellipsis,
                style: AppTheme.displayTextStyle(context, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              state.isSoft ? 'Soft Care active' : 'Classic active',
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _StyleWireframeCard(
                option: UiVariant.soft,
                selected: state.variant == UiVariant.soft,
                activeThemeMeta: state.themeMeta,
                onTap: () => notifier.setVariant(UiVariant.soft),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StyleWireframeCard(
                option: UiVariant.classic,
                selected: state.variant == UiVariant.classic,
                activeThemeMeta: state.themeMeta,
                onTap: () => notifier.setVariant(UiVariant.classic),
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        if (!state.isSoft) ...[
          // 1b. Classic Corner Radius 2x2 Visual Preview Grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Classic Corner Radius',
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.displayTextStyle(context, fontSize: 16),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${state.classicRadius.label} · ${state.classicRadius.cardPx}px',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _TwoColumnPairRow(
            items: ClassicRadius.values.sublist(0, 2),
            builder: (profile) => _ClassicRadiusCard(
              profile: profile,
              selected: state.classicRadius == profile,
              onTap: () => notifier.setClassicRadius(profile),
            ),
          ),
          const SizedBox(height: 10),
          _TwoColumnPairRow(
            items: ClassicRadius.values.sublist(2, 4),
            builder: (profile) => _ClassicRadiusCard(
              profile: profile,
              selected: state.classicRadius == profile,
              onTap: () => notifier.setClassicRadius(profile),
            ),
          ),
          const SizedBox(height: 20),
        ],

        // 2. Color Theme Palette Selector (4 Light + 3 Dark)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Color Theme',
                overflow: TextOverflow.ellipsis,
                style: AppTheme.displayTextStyle(context, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              state.themeMeta.name,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _TwoColumnPairRow(
          items: lightThemes.sublist(0, 2),
          builder: (meta) => _ColorThemeTile(
            meta: meta,
            variant: state.variant,
            selected: state.colorTheme == meta.id,
            onTap: () => notifier.setColorTheme(meta.id),
          ),
        ),
        const SizedBox(height: 10),
        _TwoColumnPairRow(
          items: lightThemes.sublist(2, 4),
          builder: (meta) => _ColorThemeTile(
            meta: meta,
            variant: state.variant,
            selected: state.colorTheme == meta.id,
            onTap: () => notifier.setColorTheme(meta.id),
          ),
        ),
        const SizedBox(height: 10),
        _FullWidthDarkThemeBanner(
          meta: sageDarkTheme,
          variant: state.variant,
          selected: state.colorTheme == sageDarkTheme.id,
          onTap: () => notifier.setColorTheme(sageDarkTheme.id),
        ),
        const SizedBox(height: 10),
        _TwoColumnPairRow(
          items: otherDarkThemes,
          builder: (meta) => _ColorThemeTile(
            meta: meta,
            variant: state.variant,
            selected: state.colorTheme == meta.id,
            onTap: () => notifier.setColorTheme(meta.id),
          ),
        ),
      ],
    );
  }
}

class _StyleWireframeCard extends StatelessWidget {
  const _StyleWireframeCard({
    required this.option,
    required this.selected,
    required this.activeThemeMeta,
    required this.onTap,
  });

  final UiVariant option;
  final bool selected;
  final ColorThemeMeta activeThemeMeta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final isSoftPreview = option == UiVariant.soft;
    final previewSwatches = activeThemeMeta.swatchesFor(option);
    final radius = BorderRadius.circular(tokens.cardRadius);

    final Color bg;
    final Color borderColor;
    final double borderWidth;

    if (tokens.isSoft) {
      bg = tokens.surface;
      borderColor = selected ? tokens.primary : tokens.borderStrong;
      borderWidth = selected ? 2.0 : 1.0;
    } else {
      bg = selected ? tokens.primarySoft : tokens.surface;
      borderColor = tokens.borderColor;
      borderWidth = tokens.borderWidth;
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: tokens.isSoft && selected ? tokens.cardShadows : const [],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mini wireframe preview reflecting the active color theme
                Container(
                  height: 64,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    borderRadius: BorderRadius.circular(isSoftPreview ? 14 : 5),
                    border: Border.all(
                      color: isSoftPreview
                          ? tokens.divider
                          : tokens.borderColor,
                      width: isSoftPreview ? 1.0 : 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            height: 10,
                            width: 44,
                            decoration: BoxDecoration(
                              color: isSoftPreview
                                  ? previewSwatches[1]
                                  : tokens.ink,
                              borderRadius: BorderRadius.circular(
                                isSoftPreview ? 999 : 2,
                              ),
                            ),
                          ),
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: previewSwatches[2],
                              borderRadius: BorderRadius.circular(
                                isSoftPreview ? 999 : 2,
                              ),
                              border: isSoftPreview
                                  ? null
                                  : Border.all(
                                      color: tokens.borderColor,
                                      width: 1,
                                    ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 20,
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(
                                  isSoftPreview ? 8 : 3,
                                ),
                                border: Border.all(
                                  color: isSoftPreview
                                      ? tokens.divider
                                      : tokens.borderColor,
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Container(
                              height: 20,
                              decoration: BoxDecoration(
                                color: isSoftPreview
                                    ? tokens.ochreSoft
                                    : previewSwatches[1],
                                borderRadius: BorderRadius.circular(
                                  isSoftPreview ? 8 : 3,
                                ),
                                border: isSoftPreview
                                    ? null
                                    : Border.all(
                                        color: tokens.borderColor,
                                        width: 1,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.displayTextStyle(context, fontSize: 14),
                      ),
                    ),
                    if (selected) const _ActiveCheckBadge(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  option.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassicRadiusCard extends StatelessWidget {
  const _ClassicRadiusCard({
    required this.profile,
    required this.selected,
    required this.onTap,
  });

  final ClassicRadius profile;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final radii = AppVisualTokens.classicRadiiFor(profile);
    final cardRadius = BorderRadius.circular(radii.card);
    final bg = selected ? tokens.primarySoft : tokens.surface;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: cardRadius,
        border: Border.all(
          color: selected ? tokens.borderStrong : tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: cardRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: cardRadius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Mini live preview showing card, input, and button corners
                Container(
                  height: 48,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: tokens.paper,
                    borderRadius: BorderRadius.circular(radii.inner),
                    border: Border.all(color: tokens.borderColor, width: 1.25),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 24,
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(radii.input),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: 1,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        width: 34,
                        height: 24,
                        decoration: BoxDecoration(
                          color: tokens.accent,
                          borderRadius: BorderRadius.circular(radii.button),
                          border: Border.all(
                            color: tokens.borderStrong,
                            width: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        profile.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.displayTextStyle(context, fontSize: 13),
                      ),
                    ),
                    if (selected) const _ActiveCheckBadge(),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  profile == ClassicRadius.soft
                      ? '${profile.cardPx}px · Default'
                      : profile.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorThemeTile extends StatelessWidget {
  const _ColorThemeTile({
    required this.meta,
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final ColorThemeMeta meta;
  final UiVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final swatches = meta.swatchesFor(variant);
    final radius = BorderRadius.circular(
      tokens.isSoft ? 20 : tokens.cardRadius,
    );

    final Color bg;
    final Color borderColor;
    final double borderWidth;

    if (tokens.isSoft) {
      bg = tokens.surface;
      borderColor = selected ? tokens.primary : tokens.borderStrong;
      borderWidth = selected ? 2.0 : 1.0;
    } else {
      bg = selected ? tokens.primarySoft : tokens.surface;
      borderColor = tokens.borderColor;
      borderWidth = tokens.borderWidth;
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: tokens.isSoft && selected ? tokens.cardShadows : const [],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _SwatchStrip(swatches: swatches),
                    if (selected)
                      const _ActiveCheckBadge()
                    else
                      Icon(
                        meta.isDark
                            ? Icons.dark_mode_outlined
                            : Icons.wb_sunny_outlined,
                        size: 15,
                        color: tokens.inkMuted,
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  meta.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.displayTextStyle(context, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(
                  '${meta.isDark ? 'Dark' : 'Light'} · ${meta.shortName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.inkMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FullWidthDarkThemeBanner extends StatelessWidget {
  const _FullWidthDarkThemeBanner({
    required this.meta,
    required this.variant,
    required this.selected,
    required this.onTap,
  });

  final ColorThemeMeta meta;
  final UiVariant variant;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final swatches = meta.swatchesFor(variant);
    final radius = BorderRadius.circular(
      tokens.isSoft ? 20 : tokens.cardRadius,
    );

    final Color bg;
    final Color borderColor;
    final double borderWidth;

    if (tokens.isSoft) {
      bg = tokens.surface;
      borderColor = selected ? tokens.primary : tokens.borderStrong;
      borderWidth = selected ? 2.0 : 1.0;
    } else {
      bg = selected ? tokens.primarySoft : tokens.surface;
      borderColor = tokens.borderColor;
      borderWidth = tokens.borderWidth;
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: tokens.isSoft && selected ? tokens.cardShadows : const [],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _SwatchStrip(swatches: swatches),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meta.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.displayTextStyle(context, fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dark · ${meta.description}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.inkMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (selected)
                  const _ActiveCheckBadge()
                else
                  Icon(
                    Icons.dark_mode_outlined,
                    size: 16,
                    color: tokens.inkMuted,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TwoColumnPairRow<T> extends StatelessWidget {
  const _TwoColumnPairRow({required this.items, required this.builder});

  final List<T> items;
  final Widget Function(T item) builder;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: builder(items[i])),
        ],
      ],
    );
  }
}

class _SwatchStrip extends StatelessWidget {
  const _SwatchStrip({required this.swatches});

  final List<Color> swatches;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final radius = BorderRadius.circular(
      tokens.isSoft || tokens.classicRadius == ClassicRadius.pill ? 999 : 4,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < swatches.length; i++) ...[
          if (i > 0) const SizedBox(width: 5),
          Container(
            width: i == 0 ? 24 : 20,
            height: 20,
            decoration: BoxDecoration(
              color: swatches[i],
              borderRadius: radius,
              border: Border.all(color: tokens.borderStrong, width: 1),
            ),
          ),
        ],
      ],
    );
  }
}

class _SplitSwatchDot extends StatelessWidget {
  const _SplitSwatchDot({
    required this.canvasColor,
    required this.primaryColor,
    required this.size,
    required this.borderColor,
  });

  final Color canvasColor;
  final Color primaryColor;
  final double size;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [canvasColor, canvasColor, primaryColor, primaryColor],
          stops: const [0.0, 0.48, 0.48, 1.0],
        ),
      ),
    );
  }
}

class _ActiveCheckBadge extends StatelessWidget {
  const _ActiveCheckBadge();

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: tokens.isSoft ? tokens.primary : tokens.accent,
        borderRadius: BorderRadius.circular(
          tokens.isSoft || tokens.classicRadius == ClassicRadius.pill ? 999 : 4,
        ),
        border: tokens.isSoft
            ? null
            : Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Icon(
        Icons.check_rounded,
        size: 13,
        color: tokens.isSoft ? tokens.onPrimary : tokens.onAccent,
      ),
    );
  }
}
