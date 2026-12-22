import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../models/visit_form_data.dart';
import 'visit_immunizations_checklist_items.dart';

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

  String _vaccineNameFor(String? vaccineId, AppLocalizations l10n) {
    if (vaccineId == null) return l10n.visitUnknownVaccine;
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
    final l10n = context.l10n;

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
              Icon(RemixIcons.syringe_line, size: 20, color: tokens.tealDeep),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitImmunizationsTitle,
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
                  l10n.visitSelectedCount(widget.selectedDoses.length),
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
            l10n.visitImmunizationsSubtitle,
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
            error: (_, _) => AppAlertBanner(
              tone: AppAlertTone.danger,
              message: l10n.visitRecommendedLoadError,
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
                        RemixIcons.checkbox_circle_line,
                        size: 20,
                        color: tokens.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.visitRecommendedEmpty,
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
                    ChecklistDoseTile(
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
              l10n.visitExtraDosesTitle,
              style: typography.body.xs.copyWith(
                color: tokens.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            for (final entry in extraEntries) ...[
              ExtraDoseTile(
                dose: entry.dose,
                vaccineName: _vaccineNameFor(entry.dose.vaccineId, l10n),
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
                    Icon(RemixIcons.add_line, size: 16, color: tokens.ink),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        l10n.visitAddOtherVaccine,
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
            InlineCustomDoseComposer(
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
