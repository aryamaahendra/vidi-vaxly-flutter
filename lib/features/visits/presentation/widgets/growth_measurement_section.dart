import 'package:flutter/material.dart';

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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.monitor_weight_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Growth Measurement',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Switch.adaptive(
                  key: const Key('growth_measurement_switch'),
                  value: enabled,
                  onChanged: onEnabledChanged,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Record physical growth parameters (weight, height, and head circumference).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (enabled) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('growth_weight_field'),
                      controller: weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Weight (kg) *',
                        hintText: 'e.g. 5.4',
                        suffixText: 'kg',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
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
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('growth_height_field'),
                      controller: heightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Height (cm) *',
                        hintText: 'e.g. 62.0',
                        suffixText: 'cm',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                      ),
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
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('growth_head_circumference_field'),
                controller: headCircumferenceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Head Circumference (cm, Optional)',
                  hintText: 'e.g. 39.5',
                  suffixText: 'cm',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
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
      ),
    );
  }
}
