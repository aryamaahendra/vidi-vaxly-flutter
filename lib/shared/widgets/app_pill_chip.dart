import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Shared pill-shaped chip shell used by [AppFilterChip] and [AppChoiceChip].
///
/// Enforces a 48x48 minimum touch target on compact widths without fixed-height
/// text clipping.
class AppPillChip extends StatelessWidget {
  const AppPillChip({
    required this.label,
    required this.selected,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.onPress,
    this.leading,
    super.key,
  });

  final String label;
  final bool selected;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final VoidCallback? onPress;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final isInteractive = onPress != null;

    return Semantics(
      button: true,
      selected: selected,
      enabled: isInteractive,
      label: label,
      child: FTappable(
        onPress: onPress,
        child: ConstrainedBox(
          // Ensure 48x48 minimum touch target on compact viewports.
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isInteractive
                  ? backgroundColor
                  : backgroundColor.withValues(alpha: colors.disabledOpacity),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: 6)],
                  Flexible(
                    child: Text(
                      label,
                      style: typography.body.xs.copyWith(
                        color: foregroundColor,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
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
