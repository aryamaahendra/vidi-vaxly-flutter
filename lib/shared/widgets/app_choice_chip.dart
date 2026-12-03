import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import 'app_pill_chip.dart';

/// Single-select choice chip built on Forui primitives.
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final isInteractive = enabled && onSelected != null;

    return AppPillChip(
      label: label,
      selected: selected,
      backgroundColor: selected ? colors.primary : colors.background,
      foregroundColor: selected ? colors.primaryForeground : colors.foreground,
      borderColor: selected ? colors.primary : colors.border,
      onPress: isInteractive ? onSelected : null,
    );
  }
}
