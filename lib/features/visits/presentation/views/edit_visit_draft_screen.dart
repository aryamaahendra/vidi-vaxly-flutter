import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/date_utils.dart';

import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../models/visit_form_data.dart';
import '../providers/visits_providers.dart';
import '../widgets/administered_doses_section.dart';
import '../widgets/growth_measurement_section.dart';
import '../widgets/kipi_reporting_section.dart';
import '../widgets/recommended_doses_section.dart';
import '../widgets/visit_date_and_vitals_section.dart';

/// Screen for editing an uncommitted clinical visit draft (`/children/:id/visits/:visitId/edit`).
class EditVisitDraftScreen extends ConsumerStatefulWidget {
  const EditVisitDraftScreen({
    super.key,
    required this.childId,
    required this.visitId,
  });

  final String childId;
  final String visitId;

  @override
  ConsumerState<EditVisitDraftScreen> createState() =>
      _EditVisitDraftScreenState();
}

class _EditVisitDraftScreenState extends ConsumerState<EditVisitDraftScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _initializedFromDraft = false;

  DateTime _visitDate = DateTime.now();
  bool _isDateEstimated = false;
  final _temperatureController = TextEditingController();

  final List<AdministeredDoseRowData> _administeredDoses = [];
  String? _duplicateDoseError;

  bool _growthEnabled = false;
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _headCircumferenceController = TextEditingController();

  bool _kipiEnabled = false;
  final List<KipiReportRowData> _kipiRows = [];
  final List<KipiReport> _persistedKipiReports = [];
  final Set<String> _initialDraftImmunizationRecordIds = {};

  int _counter = 0;

  @override
  void dispose() {
    _temperatureController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _headCircumferenceController.dispose();
    for (final d in _administeredDoses) {
      d.dispose();
    }
    for (final k in _kipiRows) {
      k.dispose();
    }
    super.dispose();
  }

  void _initializeWithVisit(Visit visit) {
    if (_initializedFromDraft) return;
    _initializedFromDraft = true;

    // Put draft in submission notifier
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(visitSubmissionProvider.notifier).setDraft(visit);
    });

    _visitDate = visit.visitDate;
    _isDateEstimated = visit.isDateEstimated;
    if (visit.temperature != null) {
      _temperatureController.text = visit.temperature.toString();
    }

    // Populate immunizations
    for (final im in visit.immunizations) {
      _initialDraftImmunizationRecordIds.add(im.id);
      _administeredDoses.add(
        AdministeredDoseRowData(
          id: 'row_${_counter++}',
          vaccineId: im.vaccineId,
          doseNumber: im.doseNumber,
          vaccineDoseScheduleId: im.vaccineDoseScheduleId,
          lotBatch: im.lotBatch ?? '',
          recordId: im.id,
        ),
      );
    }

    // Populate growth
    if (visit.growthMeasurement != null) {
      _growthEnabled = true;
      _weightController.text = visit.growthMeasurement!.weightKg.toString();
      _heightController.text = visit.growthMeasurement!.heightCm.toString();
      if (visit.growthMeasurement!.headCircumferenceCm != null) {
        _headCircumferenceController.text = visit
            .growthMeasurement!
            .headCircumferenceCm
            .toString();
      }
    }

    // Populate KIPI
    if (visit.kipiReports.isNotEmpty) {
      _kipiEnabled = true;
      for (final kp in visit.kipiReports) {
        _persistedKipiReports.add(kp);
        _kipiRows.add(
          KipiReportRowData(
            id: 'kipi_${_counter++}',
            immunizationRecordId: kp.immunizationRecordId,
            reactionTypeId: kp.reactionTypeId,
            notes: kp.notes ?? '',
          ),
        );
      }
    }
  }

  void _syncOrphanKipi() {
    final remainingDraftDoseIds = _administeredDoses
        .map((d) => d.recordId)
        .whereType<String>()
        .toSet();
    final removedDraftDoseIds = _initialDraftImmunizationRecordIds.difference(
      remainingDraftDoseIds,
    );
    if (removedDraftDoseIds.isNotEmpty) {
      _kipiRows.removeWhere((k) {
        if (k.immunizationRecordId != null &&
            removedDraftDoseIds.contains(k.immunizationRecordId)) {
          k.dispose();
          return true;
        }
        return false;
      });
    }
  }

  void _onRecommendedDoseToggled(
    DoseStatusResult dose,
    List<Vaccine> allVaccines,
  ) {
    final existingIndex = _administeredDoses.indexWhere(
      (d) => d.vaccineId == dose.vaccineId && d.doseNumber == dose.doseNumber,
    );

    setState(() {
      if (existingIndex >= 0) {
        final removed = _administeredDoses.removeAt(existingIndex);
        removed.dispose();
        _syncOrphanKipi();
      } else {
        final matchingVaccine = allVaccines
            .where((v) => v.id == dose.vaccineId)
            .firstOrNull;
        final matchingSchedule = matchingVaccine?.doses
            .where((s) => s.doseNumber == dose.doseNumber)
            .firstOrNull;

        _administeredDoses.add(
          AdministeredDoseRowData(
            id: 'row_${_counter++}',
            vaccineId: dose.vaccineId,
            doseNumber: dose.doseNumber,
            vaccineDoseScheduleId: matchingSchedule?.id,
          ),
        );
      }
      _validateDuplicates();
    });
  }

  void _addDoseRow(List<Vaccine> allVaccines) {
    setState(() {
      final defaultVaccine = allVaccines.firstOrNull;
      final scheduleId = defaultVaccine?.doses.firstOrNull?.id;
      _administeredDoses.add(
        AdministeredDoseRowData(
          id: 'row_${_counter++}',
          vaccineId: defaultVaccine?.id,
          doseNumber: 1,
          vaccineDoseScheduleId: scheduleId,
        ),
      );
      _validateDuplicates();
    });
  }

  void _removeDoseRow(int index) {
    setState(() {
      final removed = _administeredDoses.removeAt(index);
      removed.dispose();
      _syncOrphanKipi();
      _validateDuplicates();
    });
  }

  void _onVaccineChanged(int index, String? vaccineId, List<Vaccine> vaccines) {
    setState(() {
      _administeredDoses[index].vaccineId = vaccineId;
      final matchingVaccine = vaccines
          .where((v) => v.id == vaccineId)
          .firstOrNull;
      final schedule = matchingVaccine?.doses.firstOrNull;
      _administeredDoses[index].vaccineDoseScheduleId = schedule?.id;
      _validateDuplicates();
    });
  }

  void _onDoseNumberChanged(int index, int doseNumber, List<Vaccine> vaccines) {
    setState(() {
      _administeredDoses[index].doseNumber = doseNumber;
      final matchingVaccine = vaccines
          .where((v) => v.id == _administeredDoses[index].vaccineId)
          .firstOrNull;
      final schedule = matchingVaccine?.doses
          .where((s) => s.doseNumber == doseNumber)
          .firstOrNull;
      _administeredDoses[index].vaccineDoseScheduleId = schedule?.id;
      _validateDuplicates();
    });
  }

  bool _validateDuplicates() {
    final seen = <String>{};
    for (final d in _administeredDoses) {
      if (d.vaccineId != null) {
        final key = '${d.vaccineId}_${d.doseNumber}';
        if (seen.contains(key)) {
          _duplicateDoseError = 'Duplicate dose detected! Cannot record the same vaccine and dose number twice.';
          return false;
        }
        seen.add(key);
      }
    }
    _duplicateDoseError = null;
    return true;
  }

  void _addKipiRow(
    List<ImmunizationRecord> priorDoses,
    List<ReactionType> reactionTypes,
  ) {
    setState(() {
      _kipiRows.add(
        KipiReportRowData(
          id: 'kipi_${_counter++}',
          immunizationRecordId: priorDoses.firstOrNull?.id,
          reactionTypeId: reactionTypes.firstOrNull?.id,
        ),
      );
    });
  }

  void _removeKipiRow(int index) {
    setState(() {
      final removed = _kipiRows.removeAt(index);
      removed.dispose();
    });
  }

  Future<void> _submitChanges({required bool commitAfterSave}) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_validateDuplicates()) {
      setState(() {});
      return;
    }

    if (commitAfterSave) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Commit Clinical Visit?'),
          content: const Text(
            'Are you sure you want to commit this clinical visit? Committed visits cannot be edited.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('confirm_commit_draft_dialog_button'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Commit Visit'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    final tempVal = _temperatureController.text.trim();
    final temperature = tempVal.isNotEmpty ? double.tryParse(tempVal) : null;

    CreateGrowthMeasurementRecordInput? growthInput;
    if (_growthEnabled) {
      final weight = double.parse(_weightController.text.trim());
      final height = double.parse(_heightController.text.trim());
      final headVal = _headCircumferenceController.text.trim();
      final head = headVal.isNotEmpty ? double.tryParse(headVal) : null;
      growthInput = CreateGrowthMeasurementRecordInput(
        weightKg: weight,
        heightCm: height,
        headCircumferenceCm: head,
      );
    }

    final immunizationsInput = _administeredDoses
        .where((d) => d.vaccineId != null)
        .map(
          (d) => CreateImmunizationRecordInput(
            vaccineId: d.vaccineId!,
            doseNumber: d.doseNumber,
            vaccineDoseScheduleId: d.vaccineDoseScheduleId,
            lotBatch: d.lotBatchController.text.trim().isNotEmpty
                ? d.lotBatchController.text.trim()
                : null,
          ),
        )
        .toList();

    final remainingDraftDoseIds = _administeredDoses
        .map((d) => d.recordId)
        .whereType<String>()
        .toSet();
    final removedDraftDoseIds = _initialDraftImmunizationRecordIds.difference(
      remainingDraftDoseIds,
    );

    final kipiInput = _kipiEnabled
        ? _kipiRows
              .where(
                (k) =>
                    k.immunizationRecordId != null &&
                    k.reactionTypeId != null &&
                    !removedDraftDoseIds.contains(k.immunizationRecordId),
              )
              .map(
                (k) => CreateKipiReportRecordInput(
                  immunizationRecordId: k.immunizationRecordId!,
                  reactionTypeId: k.reactionTypeId!,
                  notes: k.notesController.text.trim().isNotEmpty
                      ? k.notesController.text.trim()
                      : null,
                ),
              )
              .toList()
        : <CreateKipiReportRecordInput>[];

    final updateRequest = UpdateVisitRequest(
      visitDate: _visitDate,
      temperature: temperature,
      clearTemperature: temperature == null,
      immunizations: immunizationsInput,
      growthMeasurement: growthInput,
      clearGrowthMeasurement: !_growthEnabled,
      kipiReports: kipiInput,
    );

    final notifier = ref.read(visitSubmissionProvider.notifier);
    final updated = await notifier.updateDraft(
      widget.visitId,
      updateRequest,
      childId: widget.childId,
    );

    if (updated == null || !mounted) return;

    if (commitAfterSave) {
      final committed = await notifier.commitDraft(
        widget.visitId,
        childId: widget.childId,
      );
      if (committed != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Clinical visit committed successfully.'),
            backgroundColor: Colors.green.shade800,
          ),
        );
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Draft changes saved.'),
          backgroundColor: Colors.green.shade800,
        ),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final visitDetailAsync = ref.watch(visitDetailProvider(widget.visitId));
    final vaccinesAsync = ref.watch(vaccinesCatalogProvider);
    final reactionTypesAsync = ref.watch(kipiReactionTypesCatalogProvider);
    final priorImmunizationsAsync = ref.watch(
      childPriorImmunizationsProvider(widget.childId),
    );
    final submissionState = ref.watch(visitSubmissionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Draft Visit'),
        actions: [
          if (submissionState.isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: visitDetailAsync.when(
          loading: () => const Center(
            key: Key('edit_visit_loading_indicator'),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: colorScheme.error),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to load visit details',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$error',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    key: const Key('edit_visit_retry_load_button'),
                    onPressed: () =>
                        ref.invalidate(visitDetailProvider(widget.visitId)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (visit) {
            // Guard: Committed visits are locked!
            if (visit.status == VisitStatus.committed) {
              return Center(
                key: const Key('committed_visit_lock_screen'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 56,
                        color: colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Committed Visit Locked',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Committed visits are permanently locked and cannot be edited.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        key: const Key('return_to_child_detail_button'),
                        onPressed: () => context.pop(),
                        child: const Text('Return to Child Details'),
                      ),
                    ],
                  ),
                ),
              );
            }

            // Pre-populate fields from draft visit
            _initializeWithVisit(visit);

            // Live Recommended Doses Query asOf selected visit date
            final asOfFormatted = toUtcMidnightIsoString(_visitDate);
            final recommendedDosesAsync = ref.watch(
              visitRecommendedDosesProvider(
                RecommendedDosesQuery(
                  childId: widget.childId,
                  asOfDate: asOfFormatted,
                ),
              ),
            );

            final vaccinesList = vaccinesAsync.value ?? const [];
            final reactionTypesList = reactionTypesAsync.value ?? const [];
            final remainingDraftDoseIds = _administeredDoses
                .map((d) => d.recordId)
                .whereType<String>()
                .toSet();
            final removedDraftDoseIds = _initialDraftImmunizationRecordIds
                .difference(remainingDraftDoseIds);

            final effectivePriorImmunizationsAsync = priorImmunizationsAsync
                .whenData((priorDoses) {
                  final combined = List<ImmunizationRecord>.from(priorDoses);
                  final existingIds = combined.map((d) => d.id).toSet();

                  for (final kp in _persistedKipiReports) {
                    if (removedDraftDoseIds.contains(kp.immunizationRecordId)) {
                      continue;
                    }
                    if (existingIds.contains(kp.immunizationRecordId)) {
                      continue;
                    }

                    combined.add(
                      ImmunizationRecord(
                        id: kp.immunizationRecordId,
                        visitId: kp.visitId,
                        vaccineId: '',
                        doseNumber: kp.immunizationRecord.doseNumber,
                        vaccineNameSnapshot:
                            kp.immunizationRecord.vaccineNameSnapshot,
                        createdAt: kp.createdAt,
                        updatedAt: kp.updatedAt,
                        vaccine: ImmunizationVaccine(
                          id: '',
                          name: kp.immunizationRecord.vaccineNameSnapshot,
                        ),
                      ),
                    );
                    existingIds.add(kp.immunizationRecordId);
                  }
                  return combined;
                });

            final priorDosesList =
                effectivePriorImmunizationsAsync.value ?? const [];

            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: ContentConstraint(
                maxWidth: 800,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (submissionState.hasError) ...[
                        Container(
                          key: const Key('draft_submission_error_banner'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.error_outline,
                                color: colorScheme.error,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Update Failed',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: colorScheme.onErrorContainer,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${submissionState.error}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onErrorContainer,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              FilledButton.tonal(
                                key: const Key('retry_draft_update_button'),
                                onPressed: submissionState.isLoading
                                    ? null
                                    : () => _submitChanges(
                                        commitAfterSave: false,
                                      ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Read-only Facility banner (encounters belong to facility where opened)
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: colorScheme.outlineVariant),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.local_hospital_outlined,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Facility',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                    Text(
                                      visit.facility.name,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Visit Date & Vitals
                      VisitDateAndVitalsSection(
                        visitDate: _visitDate,
                        onDateSelected: (newDate) {
                          setState(() {
                            _visitDate = newDate;
                          });
                        },
                        isDateEstimated: _isDateEstimated,
                        onDateEstimatedChanged: (val) {
                          setState(() {
                            _isDateEstimated = val;
                          });
                        },
                        temperatureController: _temperatureController,
                      ),
                      const SizedBox(height: 16),

                      // Live Recommended Doses Quick-Select Chips
                      RecommendedDosesSection(
                        statusAsync: recommendedDosesAsync,
                        selectedDoses: _administeredDoses
                            .where((d) => d.vaccineId != null)
                            .map(
                              (d) => (
                                vaccineId: d.vaccineId!,
                                doseNumber: d.doseNumber,
                              ),
                            )
                            .toList(),
                        onDoseToggled: (dose) =>
                            _onRecommendedDoseToggled(dose, vaccinesList),
                      ),
                      const SizedBox(height: 16),

                      // Administered Immunizations
                      AdministeredDosesSection(
                        doses: _administeredDoses,
                        vaccines: vaccinesList,
                        duplicateError: _duplicateDoseError,
                        onAddDose: () => _addDoseRow(vaccinesList),
                        onRemoveDose: _removeDoseRow,
                        onVaccineChanged: (index, val) =>
                            _onVaccineChanged(index, val, vaccinesList),
                        onDoseNumberChanged: (index, val) =>
                            _onDoseNumberChanged(index, val, vaccinesList),
                      ),
                      const SizedBox(height: 16),

                      // Growth Measurement
                      GrowthMeasurementSection(
                        enabled: _growthEnabled,
                        onEnabledChanged: (val) {
                          setState(() {
                            _growthEnabled = val;
                          });
                        },
                        weightController: _weightController,
                        heightController: _heightController,
                        headCircumferenceController:
                            _headCircumferenceController,
                      ),
                      const SizedBox(height: 16),

                      // KIPI Reporting Section
                      KipiReportingSection(
                        enabled: _kipiEnabled,
                        onEnabledChanged: (val) {
                          setState(() {
                            _kipiEnabled = val;
                          });
                        },
                        priorImmunizationsAsync:
                            effectivePriorImmunizationsAsync,
                        reactionTypes: reactionTypesList,
                        kipiRows: _kipiRows,
                        onAddKipiRow: () =>
                            _addKipiRow(priorDosesList, reactionTypesList),
                        onRemoveKipiRow: _removeKipiRow,
                        onPriorDoseChanged: (index, val) {
                          setState(() {
                            _kipiRows[index].immunizationRecordId = val;
                          });
                        },
                        onReactionTypeChanged: (index, val) {
                          setState(() {
                            _kipiRows[index].reactionTypeId = val;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // Action Buttons (Save Changes & Save + Commit)
                      ResponsiveBuilder(
                        compact: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FilledButton.icon(
                              key: const Key('save_changes_button'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: submissionState.isLoading
                                  ? null
                                  : () =>
                                        _submitChanges(commitAfterSave: false),
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Save Changes'),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.tonalIcon(
                              key: const Key('save_and_commit_draft_button'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48),
                              ),
                              onPressed: submissionState.isLoading
                                  ? null
                                  : () => _submitChanges(commitAfterSave: true),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Save & Commit Visit'),
                            ),
                          ],
                        ),
                        medium: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            FilledButton.icon(
                              key: const Key('save_changes_button'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(160, 48),
                              ),
                              onPressed: submissionState.isLoading
                                  ? null
                                  : () =>
                                        _submitChanges(commitAfterSave: false),
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Save Changes'),
                            ),
                            const SizedBox(width: 16),
                            FilledButton.tonalIcon(
                              key: const Key('save_and_commit_draft_button'),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(180, 48),
                              ),
                              onPressed: submissionState.isLoading
                                  ? null
                                  : () => _submitChanges(commitAfterSave: true),
                              icon: const Icon(Icons.check_circle_outline),
                              label: const Text('Save & Commit Visit'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
