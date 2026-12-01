import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/theme/appearance_provider.dart';
import '../../core/utils/breakpoints.dart';

/// Compact trigger button that opens a quick Light / Dark Color Theme switcher.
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
    final swatches = state.themeMeta.swatches;
    final borderRadius = BorderRadius.circular(tokens.buttonRadius);

    return Tooltip(
      message: 'Switch color theme',
      child: Material(
        color: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: borderRadius,
          side: BorderSide(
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
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        state.themeMeta.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: tokens.ink,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 5),
                  Icon(
                    state.isDark
                        ? Icons.dark_mode_outlined
                        : Icons.wb_sunny_outlined,
                    size: 16,
                    color: tokens.ink,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Color Theme',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.inkMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  state.themeMeta.shortName,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _TwoColumnPairRow(
            items: kColorThemes,
            builder: (meta) => _QuickThemeChip(
              meta: meta,
              selected: state.colorTheme == meta.id,
              onTap: () => notifier.setColorTheme(meta.id),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickThemeChip extends StatelessWidget {
  const _QuickThemeChip({
    required this.meta,
    required this.selected,
    required this.onTap,
  });

  final ColorThemeMeta meta;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final swatches = meta.swatches;
    final radius = BorderRadius.circular(tokens.innerRadius);
    final bg = selected ? tokens.primarySoft : tokens.surface;
    final side = BorderSide(
      color: selected ? tokens.borderColor : tokens.divider,
      width: selected ? tokens.borderWidth : 1,
    );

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
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                meta.isDark
                    ? Icons.dark_mode_outlined
                    : Icons.wb_sunny_outlined,
                size: 14,
                color: tokens.ink.withValues(alpha: 0.75),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Appearance settings section for the Profile screen (Sage Botanical light / Obsidian Violet dark).
class AppearanceSettingsSection extends ConsumerWidget {
  const AppearanceSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appearanceProvider);
    final notifier = ref.read(appearanceProvider.notifier);
    final tokens = context.visualTokens;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
          items: kColorThemes,
          builder: (meta) => _ColorThemeTile(
            meta: meta,
            selected: state.colorTheme == meta.id,
            onTap: () => notifier.setColorTheme(meta.id),
          ),
        ),
      ],
    );
  }
}

class _ColorThemeTile extends StatelessWidget {
  const _ColorThemeTile({
    required this.meta,
    required this.selected,
    required this.onTap,
  });

  final ColorThemeMeta meta;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(tokens.cardRadius);
    final bg = selected ? tokens.primarySoft : tokens.surface;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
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
                    _SwatchStrip(swatches: meta.swatches),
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
    final radius = BorderRadius.circular(4);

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
        color: tokens.accent,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Icon(Icons.check_rounded, size: 13, color: tokens.onAccent),
    );
  }
}
