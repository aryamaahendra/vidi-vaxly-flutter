import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import 'app_pill_chip.dart';

/// Toggleable multi-select filter chip built on Forui primitives.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final isInteractive = enabled && onSelected != null;
    final foregroundColor = selected
        ? colors.primaryForeground
        : colors.secondaryForeground;

    return AppPillChip(
      label: label,
      selected: selected,
      backgroundColor: selected ? colors.primary : colors.secondary,
      foregroundColor: foregroundColor,
      borderColor: selected ? context.visualTokens.borderColor : colors.border,
      onPress: isInteractive ? () => onSelected!(!selected) : null,
      leading: selected
          ? IconTheme(
              data: IconThemeData(color: foregroundColor, size: 16),
              child: context.theme.icons.check(context),
            )
          : null,
    );
  }
}
