import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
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
    final l10n = context.l10n;

    final weightField = FTextFormField(
      key: const Key('growth_weight_field'),
      control: FTextFieldControl.managed(controller: weightController),
      label: Text(l10n.visitWeightLabel),
      hint: l10n.visitWeightHint,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (!enabled) return null;
        if (val == null || val.trim().isEmpty) {
          return l10n.visitWeightRequired;
        }
        final parsed = double.tryParse(val.trim());
        if (parsed == null) {
          return l10n.visitInvalidNumber;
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
      label: Text(l10n.visitHeightLabel),
      hint: l10n.visitHeightHint,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: (val) {
        if (!enabled) return null;
        if (val == null || val.trim().isEmpty) {
          return l10n.visitHeightRequired;
        }
        final parsed = double.tryParse(val.trim());
        if (parsed == null) {
          return l10n.visitInvalidNumber;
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
              Icon(RemixIcons.scales_3_line, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitGrowthSectionTitle,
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
            l10n.visitGrowthSectionSubtitle,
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
              label: Text(l10n.visitHeadCircLabel),
              hint: l10n.visitHeadCircHint,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (val) {
                if (!enabled || val == null || val.trim().isEmpty) {
                  return null;
                }
                final parsed = double.tryParse(val.trim());
                if (parsed == null) {
                  return l10n.visitInvalidNumber;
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
