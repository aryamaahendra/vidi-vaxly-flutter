import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Form section for anthropometric growth measurements (weight, height, head circumference).
class GrowthMeasurementSection extends StatelessWidget {
  const GrowthMeasurementSection({
    super.key,
    required this.enabled,
    required this.onEnabledChanged,
    required this.weightController,
    required this.heightController,
    required this.headCircumferenceController,
  });

  final bool enabled;
  final ValueChanged<bool> onEnabledChanged;
  final TextEditingController weightController;
  final TextEditingController heightController;
  final TextEditingController headCircumferenceController;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    final weightField = FTextFormField(
      key: const Key('growth_weight_field'),
      control: FTextFieldControl.managed(controller: weightController),
      label: const Text('Weight (kg) *'),
      hint: 'e.g. 5.4',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (!enabled) return null;
        if (val == null || val.trim().isEmpty) {
          return 'Weight required';
        }
        final parsed = double.tryParse(val.trim());
        if (parsed == null) {
          return 'Invalid number';
        }
        if (parsed < 0.5 || parsed > 200.0) {
          return '0.5 - 200 kg';
        }
        return null;
      },
    );

    final heightField = FTextFormField(
      key: const Key('growth_height_field'),
      control: FTextFieldControl.managed(controller: heightController),
      label: const Text('Height (cm) *'),
      hint: 'e.g. 62.0',
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (!enabled) return null;
        if (val == null || val.trim().isEmpty) {
          return 'Height required';
        }
        final parsed = double.tryParse(val.trim());
        if (parsed == null) {
          return 'Invalid number';
        }
        if (parsed < 30.0 || parsed > 250.0) {
          return '30 - 250 cm';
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
              Icon(FLucideIcons.scale, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Growth Measurement',
                  style: context.theme.typography.display.xs,
                ),
              ),
              FSwitch(
                key: const Key('growth_measurement_switch'),
                value: enabled,
                onChange: onEnabledChanged,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Record physical growth parameters (weight, height, and head circumference).',
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
          if (enabled) ...[
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 400) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      weightField,
                      const SizedBox(height: 12),
                      heightField,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: weightField),
                    const SizedBox(width: 12),
                    Expanded(child: heightField),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            FTextFormField(
              key: const Key('growth_head_circumference_field'),
              control: FTextFieldControl.managed(
                controller: headCircumferenceController,
              ),
              label: const Text('Head Circumference (cm, Optional)'),
              hint: 'e.g. 39.5',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (val) {
                if (!enabled || val == null || val.trim().isEmpty) {
                  return null;
                }
                final parsed = double.tryParse(val.trim());
                if (parsed == null) {
                  return 'Invalid number';
                }
                if (parsed < 20.0 || parsed > 100.0) {
                  return '20 - 100 cm';
                }
                return null;
              },
            ),
          ],
        ],
      ),
    );
  }
}
