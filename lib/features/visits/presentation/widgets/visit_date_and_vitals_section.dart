import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Form section for visit encounter date, estimated date toggle, and body temperature.
class VisitDateAndVitalsSection extends StatelessWidget {
  const VisitDateAndVitalsSection({
    super.key,
    required this.visitDate,
    required this.onDateSelected,
    required this.isDateEstimated,
    required this.onDateEstimatedChanged,
    required this.temperatureController,
  });

  final DateTime visitDate;
  final ValueChanged<DateTime> onDateSelected;
  final bool isDateEstimated;
  final ValueChanged<bool> onDateEstimatedChanged;
  final TextEditingController temperatureController;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    final datePicker = AppDatePickerField(
      key: const Key('visit_date_picker_button'),
      label: l10n.visitDateLabel,
      value: visitDate,
      clearable: false,
      onChanged: (picked) {
        if (picked != null) {
          onDateSelected(picked);
        }
      },
    );

    final tempField = FTextFormField(
      key: const Key('temperature_field'),
      control: FTextFieldControl.managed(controller: temperatureController),
      label: Text(l10n.visitTempLabel),
      hint: l10n.visitTempHint,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return null;
        final parsed = double.tryParse(val.trim());
        if (parsed == null) return l10n.visitInvalidNumber;
        if (parsed < 30.0 || parsed > 45.0) {
          return l10n.visitTempRangeError;
        }
        return null;
      },
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(RemixIcons.calendar_line, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitDateVitalsSectionTitle,
                  style: context.theme.typography.display.xs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 460) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [datePicker, const SizedBox(height: 12), tempField],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: datePicker),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: tempField),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          FCheckbox(
            key: const Key('is_date_estimated_checkbox'),
            value: isDateEstimated,
            onChange: onDateEstimatedChanged,
            label: Text(l10n.visitDateEstimatedLabel),
          ),
        ],
      ),
    );
  }
}
