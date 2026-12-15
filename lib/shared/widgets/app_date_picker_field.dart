import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../core/l10n/l10n_extensions.dart';

/// Touch-friendly date picker field built on Forui's [FDateField.calendar].
///
/// Wraps [FDateField.calendar] with a clear action when a date is selected so
/// mobile users can pick, update, or clear dates without overflow.
class AppDatePickerField extends StatelessWidget {
  const AppDatePickerField({
    required this.onChanged,
    this.value,
    this.label,
    this.description,
    this.clearable = true,
    this.enabled = true,
    super.key,
  });

  final DateTime? value;
  final ValueChanged<DateTime?>? onChanged;
  final String? label;
  final String? description;
  final bool clearable;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FDateField.calendar(
          label: label != null ? Text(label!) : null,
          description: description != null ? Text(description!) : null,
          enabled: enabled,
          selectionControl: FDateSelectionControl.liftedSingle(
            value: value,
            onChange: onChanged ?? (_) {},
          ),
        ),
        if (clearable && value != null && enabled && onChanged != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: FTappable(
              key: const Key('date_picker_clear'),
              onPress: () => onChanged!(null),
              child: ConstrainedBox(
                // Ensure 48x48 minimum touch target for the clear action.
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Text(
                    context.l10n.datePickerClearDate,
                    style: typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
