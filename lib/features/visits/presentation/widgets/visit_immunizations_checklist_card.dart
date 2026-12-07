import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../models/visit_form_data.dart';

/// Unified clinical checklist for recording due/overdue and off-schedule doses.
class VisitImmunizationsChecklistCard extends StatefulWidget {
  const VisitImmunizationsChecklistCard({
    super.key,
    required this.statusAsync,
    required this.vaccines,
    required this.selectedDoses,
    required this.duplicateError,
    required this.onToggleRecommended,
    required this.onAddCustomDose,
    required this.onRemoveDoseAt,
  });

  final AsyncValue<ImmunizationStatus> statusAsync;
  final List<Vaccine> vaccines;
  final List<AdministeredDoseRowData> selectedDoses;
  final String? duplicateError;
  final ValueChanged<DoseStatusResult> onToggleRecommended;
  final void Function({
    required String vaccineId,
    required int doseNumber,
    String? lotBatch,
  })
  onAddCustomDose;
  final ValueChanged<int> onRemoveDoseAt;

  @override
  State<VisitImmunizationsChecklistCard> createState() =>
      _VisitImmunizationsChecklistCardState();
}

class _VisitImmunizationsChecklistCardState
    extends State<VisitImmunizationsChecklistCard> {
  bool _showCustomComposer = false;
  String? _customVaccineId;
  int _customDoseNumber = 1;
  final _customLotController = TextEditingController();

  @override
  void dispose() {
    _customLotController.dispose();
    super.dispose();
  }

  AdministeredDoseRowData? _findSelected(String vaccineId, int doseNumber) {
    for (final d in widget.selectedDoses) {
      if (d.vaccineId == vaccineId && d.doseNumber == doseNumber) {
        return d;
      }
    }
    return null;
  }

  String _vaccineNameFor(String? vaccineId) {
    if (vaccineId == null) return 'Unknown Vaccine';
    for (final v in widget.vaccines) {
      if (v.id == vaccineId) return v.name;
    }
    return vaccineId;
  }

  void _openComposer() {
    if (widget.vaccines.isEmpty) return;
    final first = widget.vaccines.first;
    final firstDose = first.doses.isNotEmpty
        ? (first.doses.map((d) => d.doseNumber).toList()..sort()).first
        : 1;
    setState(() {
      _customVaccineId ??= first.id;
      _customDoseNumber = firstDose;
      _showCustomComposer = true;
    });
  }

  void _confirmCustomDose() {
    final vaccineId = _customVaccineId ?? widget.vaccines.firstOrNull?.id;
    if (vaccineId == null) return;

    final lot = _customLotController.text.trim();
    widget.onAddCustomDose(
      vaccineId: vaccineId,
      doseNumber: _customDoseNumber,
      lotBatch: lot.isEmpty ? null : lot,
    );
    setState(() {
      _customLotController.clear();
      _showCustomComposer = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    final recommendedDoses = widget.statusAsync.maybeWhen(
      data: (status) {
        final combined = <DoseStatusResult>[
          ...status.overdueDoses,
          ...status.nextDueDoses,
        ];
        final seen = <String>{};
        final unique = <DoseStatusResult>[];
        for (final d in combined) {
          final key = '${d.vaccineId}_${d.doseNumber}';
          if (seen.add(key)) unique.add(d);
        }
        return unique;
      },
      orElse: () => const <DoseStatusResult>[],
    );

    final recommendedKeys = {
      for (final d in recommendedDoses) '${d.vaccineId}_${d.doseNumber}',
    };

    // Extra / off-schedule doses preserve their original index for removal.
    final extraEntries = <({int index, AdministeredDoseRowData dose})>[];
    for (var i = 0; i < widget.selectedDoses.length; i++) {
      final d = widget.selectedDoses[i];
      final key = '${d.vaccineId}_${d.doseNumber}';
      if (!recommendedKeys.contains(key)) {
        extraEntries.add((index: i, dose: d));
      }
    }

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.syringe, size: 20, color: tokens.tealDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Immunizations',
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: typography.body.lg.fontSize,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: widget.selectedDoses.isEmpty
                      ? tokens.paperAlt
                      : tokens.primarySoft,
                  borderRadius: BorderRadius.circular(tokens.badgeRadius),
                  border: Border.all(
                    color: tokens.borderColor,
                    width: tokens.borderWidth,
                  ),
                ),
                child: Text(
                  '${widget.selectedDoses.length} selected',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: typography.body.xs3.fontSize,
                    fontWeight: FontWeight.w600,
                    color: widget.selectedDoses.isEmpty
                        ? tokens.inkMuted
                        : tokens.primarySoftText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap any due dose to mark it given today. Add lot numbers only when needed.',
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 14),

          if (widget.duplicateError != null) ...[
            AppAlertBanner(
              key: const Key('duplicate_dose_error_banner'),
              tone: AppAlertTone.danger,
              message: widget.duplicateError!,
            ),
            const SizedBox(height: 12),
          ],

          // Recommended / Due & Overdue Checklist
          widget.statusAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: FCircularProgress(size: .sm)),
            ),
            error: (_, _) => const AppAlertBanner(
              tone: AppAlertTone.danger,
              message: 'Unable to evaluate recommended doses for this date.',
            ),
            data: (_) {
              if (recommendedDoses.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.paperAlt,
                    borderRadius: BorderRadius.circular(tokens.innerRadius),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        FLucideIcons.circleCheck,
                        size: 20,
                        color: tokens.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'No scheduled doses are due or overdue as of this visit date.',
                          style: typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: [
                  for (var i = 0; i < recommendedDoses.length; i++) ...[
                    _ChecklistDoseTile(
                      dose: recommendedDoses[i],
                      selectedDose: _findSelected(
                        recommendedDoses[i].vaccineId,
                        recommendedDoses[i].doseNumber,
                      ),
                      onToggle: () =>
                          widget.onToggleRecommended(recommendedDoses[i]),
                    ),
                    if (i < recommendedDoses.length - 1)
                      const SizedBox(height: 10),
                  ],
                ],
              );
            },
          ),

          // Additional / Off-Schedule Doses
          if (extraEntries.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Container(height: 1, color: tokens.divider),
            ),
            Text(
              'Additional / Off-Schedule Doses',
              style: typography.body.xs.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final entry in extraEntries) ...[
              _ExtraDoseTile(
                dose: entry.dose,
                vaccineName: _vaccineNameFor(entry.dose.vaccineId),
                removeButtonKey: Key('remove_dose_button_${entry.index}'),
                onRemove: () => widget.onRemoveDoseAt(entry.index),
              ),
              const SizedBox(height: 8),
            ],
          ],

          const SizedBox(height: 12),

          // Add Other Vaccine toggle or inline composer
          if (!_showCustomComposer)
            FTappable(
              key: const Key('add_dose_row_button'),
              onPress: widget.vaccines.isEmpty ? null : _openComposer,
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(tokens.inputRadius),
                  border: Border.all(color: tokens.divider),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(FLucideIcons.plus, size: 16, color: tokens.ink),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Add Other Vaccine',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.sm.copyWith(
                          color: tokens.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _InlineCustomDoseComposer(
              vaccines: widget.vaccines,
              selectedVaccineId: _customVaccineId ?? widget.vaccines.first.id,
              selectedDoseNumber: _customDoseNumber,
              lotController: _customLotController,
              onVaccineChanged: (id) {
                final v = widget.vaccines.firstWhere((item) => item.id == id);
                final firstDose = v.doses.isNotEmpty
                    ? (v.doses.map((d) => d.doseNumber).toList()..sort()).first
                    : 1;
                setState(() {
                  _customVaccineId = id;
                  _customDoseNumber = firstDose;
                });
              },
              onDoseNumberChanged: (n) => setState(() => _customDoseNumber = n),
              onCancel: () => setState(() => _showCustomComposer = false),
              onConfirm: _confirmCustomDose,
            ),
        ],
      ),
    );
  }
}

class _ChecklistDoseTile extends StatelessWidget {
  const _ChecklistDoseTile({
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
                              FLucideIcons.check,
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
                            '${dose.vaccineName} · Dose ${dose.doseNumber}',
                            style: typography.body.sm.copyWith(
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? tokens.primarySoftText
                                  : tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Scheduled at ${dose.recommendedAgeMonths} mo',
                            style: typography.body.xs2.copyWith(
                              color: tokens.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(
                      label: isOverdue ? 'Overdue' : 'Due',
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
                  label: const Text('Lot / Batch # (Optional)'),
                  hint: 'e.g. OPV-26B4',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExtraDoseTile extends StatelessWidget {
  const _ExtraDoseTile({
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
                  '$vaccineName · Dose ${dose.doseNumber}',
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
                      FLucideIcons.trash2,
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
            label: const Text('Lot / Batch # (Optional)'),
            hint: 'e.g. LOT-2026-A1',
          ),
        ],
      ),
    );
  }
}

class _InlineCustomDoseComposer extends StatelessWidget {
  const _InlineCustomDoseComposer({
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
            'Add Other Vaccine',
            style: typography.body.sm.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 10),
          FSelect<String>(
            key: const Key('other_vaccine_select'),
            label: const Text('Vaccine'),
            hint: 'Select vaccine',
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
            'Select Dose #',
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
                _DoseNumberTile(
                  doseNumber: d,
                  selected: d == selectedDoseNumber,
                  onPress: () => onDoseNumberChanged(d),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FTextFormField(
            control: FTextFieldControl.managed(controller: lotController),
            label: const Text('Lot / Batch # (Optional)'),
            hint: 'e.g. LOT-2026-A1',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FButton(
                  variant: .outline,
                  onPress: onCancel,
                  child: const Flexible(
                    child: Text(
                      'Cancel',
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
                  prefix: const Icon(FLucideIcons.plus, size: 16),
                  onPress: onConfirm,
                  child: const Flexible(
                    child: Text(
                      'Add Dose',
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

class _DoseNumberTile extends StatelessWidget {
  const _DoseNumberTile({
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
            'Dose $doseNumber',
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
