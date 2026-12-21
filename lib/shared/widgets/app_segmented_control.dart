import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Option item for [AppSegmentedControl].
class AppSegmentOption<T> {
  const AppSegmentOption({required this.value, required this.label});

  final T value;
  final String label;
}

/// Mutually exclusive segmented control built on Forui primitives.
///
/// Uses flexible segment widths and vertical padding instead of fixed heights
/// so labels do not clip under large system font scaling.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final List<AppSegmentOption<T>> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final isInteractive = enabled && onChanged != null;
    const inset = 4.0;
    final outerRadius = tokens.inputRadius;
    // Concentric inner corner radius accounting for padding inset and border width.
    final innerRadius = math.max(0.0, outerRadius - inset - 1.0);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(outerRadius),
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(inset),
        child: Row(
          children: [
            for (final option in options)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: option.value == selected,
                  enabled: isInteractive,
                  label: option.label,
                  child: FTappable(
                    onPress: isInteractive
                        ? () => onChanged!(option.value)
                        : null,
                    child: ConstrainedBox(
                      // Ensure accessible 48x48 minimum touch target without fixed-height clipping.
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: option.value == selected
                              ? colors.background
                              : colors.muted.withValues(alpha: 0),
                          borderRadius: BorderRadius.circular(innerRadius),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 10,
                          ),
                          child: Center(
                            child: Text(
                              option.label,
                              textAlign: TextAlign.center,
                              style: typography.body.xs.copyWith(
                                color: option.value == selected
                                    ? colors.foreground
                                    : colors.mutedForeground,
                                fontWeight: option.value == selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
