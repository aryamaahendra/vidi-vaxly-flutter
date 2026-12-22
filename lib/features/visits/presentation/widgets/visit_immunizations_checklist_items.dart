import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../models/visit_form_data.dart';

class ChecklistDoseTile extends StatelessWidget {
  const ChecklistDoseTile({
    super.key,
    required this.dose,
    required this.selectedDose,
    required this.onToggle,
  });

  final DoseStatusResult dose;
  final AdministeredDoseRowData? selectedDose;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final isSelected = selectedDose != null;
    final isOverdue = dose.status == DoseStatus.overdue;

    return Container(
      decoration: BoxDecoration(
        color: isSelected ? tokens.primarySoft : tokens.surface,
        borderRadius: BorderRadius.circular(tokens.inputRadius),
        border: Border.all(
          color: isSelected ? tokens.borderColor : tokens.divider,
          width: tokens.borderWidth,
        ),
      ),
      child: Column(
        children: [
          FTappable(
            key: Key('recommended_chip_${dose.vaccineId}_${dose.doseNumber}'),
            onPress: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 54),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    // Tactile checkbox square
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: isSelected ? tokens.primary : tokens.surface,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: isSelected
                              ? tokens.borderColor
                              : tokens.inkMuted,
                          width: tokens.borderWidth,
                        ),
                      ),
                      child: isSelected
                          ? Icon(
                              RemixIcons.check_line,
                              size: 15,
                              color: tokens.onPrimary,
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.visitVaccineDoseTitle(
                              dose.vaccineName,
                              dose.doseNumber,
                            ),
                            style: typography.body.sm.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? tokens.primarySoftText
                                  : tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.visitScheduledAtAge(dose.recommendedAgeMonths),
                            style: typography.body.xs2.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: isOverdue
                          ? l10n.immunizationStatusOverdue
                          : l10n.visitDoseDueBadge,
                      type: isOverdue
                          ? StatusBadgeType.overdue
                          : StatusBadgeType.dueSoon,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (isSelected) ...[
            Container(height: 1, color: tokens.divider),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: SizedBox(
                width: double.infinity,
                child: FTextFormField(
                  control: FTextFieldControl.managed(
                    controller: selectedDose!.lotBatchController,
                  ),
                  label: Text(l10n.visitLotBatchShortLabel),
                  hint: l10n.visitLotBatchShortHint,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ExtraDoseTile extends StatelessWidget {
  const ExtraDoseTile({
    super.key,
    required this.dose,
    required this.vaccineName,
    required this.removeButtonKey,
    required this.onRemove,
  });

  final AdministeredDoseRowData dose;
  final String vaccineName;
  final Key removeButtonKey;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.primarySoft,
        borderRadius: BorderRadius.circular(tokens.inputRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.visitVaccineDoseTitle(vaccineName, dose.doseNumber),
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.primarySoftText,
                  ),
                ),
              ),
              FTappable(
                key: removeButtonKey,
                onPress: onRemove,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: Center(
                    child: Icon(
                      RemixIcons.delete_bin_line,
                      size: 16,
                      color: context.theme.colors.destructive,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FTextFormField(
            control: FTextFieldControl.managed(
              controller: dose.lotBatchController,
            ),
            label: Text(l10n.visitLotBatchShortLabel),
            hint: l10n.visitLotBatchAltHint,
          ),
        ],
      ),
    );
  }
}

class InlineCustomDoseComposer extends StatelessWidget {
  const InlineCustomDoseComposer({
    super.key,
    required this.vaccines,
    required this.selectedVaccineId,
    required this.selectedDoseNumber,
    required this.lotController,
    required this.onVaccineChanged,
    required this.onDoseNumberChanged,
    required this.onCancel,
    required this.onConfirm,
  });

  final List<Vaccine> vaccines;
  final String selectedVaccineId;
  final int selectedDoseNumber;
  final TextEditingController lotController;
  final ValueChanged<String> onVaccineChanged;
  final ValueChanged<int> onDoseNumberChanged;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final selectedVaccine = vaccines.firstWhere(
      (v) => v.id == selectedVaccineId,
      orElse: () => vaccines.first,
    );
    final doseNumbers = selectedVaccine.doses.isNotEmpty
        ? (selectedVaccine.doses.map((d) => d.doseNumber).toSet().toList()
            ..sort())
        : const [1, 2, 3, 4];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.inputRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.visitAddOtherVaccine,
            style: typography.body.sm.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          FSelect<String>(
            key: const Key('other_vaccine_select'),
            label: Text(l10n.visitVaccineLabel),
            hint: l10n.visitVaccineHint,
            control: FSelectControl.lifted(
              value: selectedVaccine.id,
              onChange: (val) {
                if (val != null) {
                  onVaccineChanged(val);
                }
              },
            ),
            items: {for (final v in vaccines) v.name: v.id},
          ),
          const SizedBox(height: 12),
          Text(
            l10n.visitSelectDoseNumber,
            style: typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in doseNumbers)
                DoseNumberTile(
                  doseNumber: d,
                  selected: d == selectedDoseNumber,
                  onPress: () => onDoseNumberChanged(d),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FTextFormField(
            control: FTextFieldControl.managed(controller: lotController),
            label: Text(l10n.visitLotBatchShortLabel),
            hint: l10n.visitLotBatchAltHint,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FButton(
                  variant: .outline,
                  onPress: onCancel,
                  child: Flexible(
                    child: Text(
                      l10n.commonCancel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FButton(
                  key: const Key('confirm_custom_dose_button'),
                  style: .delta(
                    decoration: .delta([
                      .all(
                        .value(
                          BoxDecoration(
                            color: context.theme.colors.primary,
                            borderRadius: BorderRadius.circular(
                              tokens.buttonRadius,
                            ),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: tokens.borderWidth,
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  prefix: const Icon(RemixIcons.add_line, size: 16),
                  onPress: onConfirm,
                  child: Flexible(
                    child: Text(
                      l10n.visitAddDoseButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DoseNumberTile extends StatelessWidget {
  const DoseNumberTile({
    super.key,
    required this.doseNumber,
    required this.selected,
    required this.onPress,
  });

  final int doseNumber;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return FTappable(
      onPress: onPress,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 56, minHeight: 48),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? tokens.primary : tokens.surface,
            borderRadius: BorderRadius.circular(tokens.innerRadius),
            border: Border.all(
              color: selected ? tokens.borderColor : tokens.divider,
              width: tokens.borderWidth,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            context.l10n.immunizationDoseLabel(doseNumber),
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.xs2.fontSize,
              fontWeight: FontWeight.w700,
              color: selected ? tokens.onPrimary : tokens.ink,
            ),
          ),
        ),
      ),
    );
  }
}
