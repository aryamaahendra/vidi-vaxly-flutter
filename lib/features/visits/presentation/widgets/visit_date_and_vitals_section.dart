import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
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

    final datePicker = AppDatePickerField(
      key: const Key('visit_date_picker_button'),
      label: 'Visit Date *',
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
      label: const Text('Temp (°C, Optional)'),
      hint: 'e.g. 36.8',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (val == null || val.trim().isEmpty) return null;
        final parsed = double.tryParse(val.trim());
        if (parsed == null) return 'Invalid number';
        if (parsed < 30.0 || parsed > 45.0) {
          return '30.0 - 45.0 °C';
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
              Icon(FLucideIcons.calendar, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Encounter Date & Vitals',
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
            label: const Text('Encounter date is estimated / approximate'),
          ),
        ],
      ),
    );
  }
}
