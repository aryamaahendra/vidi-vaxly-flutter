import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/child_providers.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../models/visit_form_data.dart';
import '../providers/visits_providers.dart';
import '../widgets/administered_doses_section.dart';
import '../widgets/facility_selector_section.dart';
import '../widgets/growth_measurement_section.dart';
import '../widgets/kipi_reporting_section.dart';
import '../widgets/recommended_doses_section.dart';
import '../widgets/visit_date_and_vitals_section.dart';

/// Screen for recording a new clinical visit encounter (`/children/:id/visits/new`).
class NewVisitScreen extends ConsumerStatefulWidget {
  const NewVisitScreen({super.key, required this.childId});

  final String childId;

  @override
  ConsumerState<NewVisitScreen> createState() => _NewVisitScreenState();
}

class _NewVisitScreenState extends ConsumerState<NewVisitScreen> {
  final _formKey = GlobalKey<FormState>();

  // State
  String? _selectedFacilityId;
  DateTime _visitDate = DateTime.now();
  bool _isDateEstimated = false;
  final _temperatureController = TextEditingController();

  // Administered Doses
  final List<AdministeredDoseRowData> _administeredDoses = [];
  String? _duplicateDoseError;

  // Growth Measurement
  bool _growthEnabled = false;
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _headCircumferenceController = TextEditingController();

  // KIPI Reporting
  bool _kipiEnabled = false;
  final List<KipiReportRowData> _kipiRows = [];

  bool _initializedFacility = false;
  int _counter = 0;

  bool? _lastAttemptedCommit;
  @override
  void initState() {
    super.initState();
    // Fresh idempotency key for every new visit entry
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(visitSubmissionProvider.notifier).resetKey();
    });
  }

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

  void _setupDefaultFacility(List<Facility> facilities, dynamic child) {
    if (_initializedFacility || facilities.isEmpty) return;
    _initializedFacility = true;

    final childWilayahId = child?.wilayah.id as String?;
    final result = resolveSmartDefaultFacility(
      assignedFacilities: facilities,
      childWilayahId: childWilayahId,
    );

    if (result is FacilitySelected) {
      setState(() {
        _selectedFacilityId = result.facility.id;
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

  Future<void> _submit({required bool commit, bool isRetry = false}) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_validateDuplicates()) {
      setState(() {});
      return;
    }

    if (commit && !isRetry) {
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
              key: const Key('confirm_commit_dialog_button'),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Commit Visit'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;
    }

    _lastAttemptedCommit = commit;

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

    final kipiInput = _kipiEnabled
        ? _kipiRows
              .where(
                (k) =>
                    k.immunizationRecordId != null && k.reactionTypeId != null,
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

    final request = CreateVisitRequest(
      childId: widget.childId,
      facilityId: _selectedFacilityId!,
      visitDate: _visitDate,
      isDateEstimated: _isDateEstimated,
      temperature: temperature,
      commit: commit,
      immunizations: immunizationsInput,
      growthMeasurement: growthInput,
      kipiReports: kipiInput,
    );

    final notifier = ref.read(visitSubmissionProvider.notifier);
    final result = await notifier.submitVisit(request);

    if (mounted && result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            commit
                ? 'Clinical visit committed successfully.'
                : 'Visit draft saved.',
          ),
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

    // Data dependencies
    final childAsync = ref.watch(childDetailProvider(widget.childId));
    final user = ref.watch(currentUserProvider);
    final myFacilitiesAsync = ref.watch(myFacilitiesProvider);
    final allFacilitiesAsync = ref.watch(
      facilitiesProvider(const FacilityListQuery(pageSize: 1000)),
    );
    final vaccinesAsync = ref.watch(vaccinesCatalogProvider);
    final reactionTypesAsync = ref.watch(kipiReactionTypesCatalogProvider);
    final priorImmunizationsAsync = ref.watch(
      childPriorImmunizationsProvider(widget.childId),
    );

    final submissionState = ref.watch(visitSubmissionProvider);

    // Determine relevant facilities list based on UserRole
    final isAdmin = user?.role == UserRole.admin;
    final List<Facility> facilities;
    if (isAdmin) {
      facilities = allFacilitiesAsync.value?.items ?? const [];
    } else {
      facilities = myFacilitiesAsync.value ?? const [];
    }

    final hasNoFacilities =
        !isAdmin && myFacilitiesAsync.hasValue && facilities.isEmpty;

    // Trigger smart defaulting once child and facilities are loaded
    if (childAsync.hasValue && facilities.isNotEmpty) {
      _setupDefaultFacility(facilities, childAsync.value);
    }

    // Live Recommended Doses Query asOf selected visit date
    final asOfFormatted = toUtcMidnightIsoString(_visitDate);
    final recommendedDosesAsync = ref.watch(
      visitRecommendedDosesProvider(
        RecommendedDosesQuery(childId: widget.childId, asOfDate: asOfFormatted),
      ),
    );

    final vaccinesList = vaccinesAsync.value ?? const [];
    final reactionTypesList = reactionTypesAsync.value ?? const [];
    final priorDosesList = priorImmunizationsAsync.value ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Record Clinical Visit'),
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
        child: SingleChildScrollView(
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
                      key: const Key('submission_error_banner'),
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
                                  'Submission Failed',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${submissionState.error}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonal(
                            key: const Key('retry_submission_button'),
                            onPressed: submissionState.isLoading
                                ? null
                                : () => _submit(
                                    commit: _lastAttemptedCommit ?? false,
                                    isRetry: true,
                                  ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 1. Facility Selector
                  FacilitySelectorSection(
                    facilities: facilities,
                    selectedFacilityId: _selectedFacilityId,
                    hasNoFacilitiesAssigned: hasNoFacilities,
                    onFacilityChanged: (val) {
                      setState(() {
                        _selectedFacilityId = val;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // 2. Visit Date & Temperature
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

                  // 3. Recommended Doses Quick-Select Chips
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

                  // 4. Administered Immunization Records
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

                  // 5. Growth Measurement Section
                  GrowthMeasurementSection(
                    enabled: _growthEnabled,
                    onEnabledChanged: (val) {
                      setState(() {
                        _growthEnabled = val;
                      });
                    },
                    weightController: _weightController,
                    heightController: _heightController,
                    headCircumferenceController: _headCircumferenceController,
                  ),
                  const SizedBox(height: 16),

                  // 6. KIPI Reporting Section
                  KipiReportingSection(
                    enabled: _kipiEnabled,
                    onEnabledChanged: (val) {
                      setState(() {
                        _kipiEnabled = val;
                      });
                    },
                    priorImmunizationsAsync: priorImmunizationsAsync,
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

                  // 7. Action Buttons (Draft vs Commit)
                  ResponsiveBuilder(
                    compact: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          key: const Key('save_and_commit_button'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: true),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Save & Commit Visit'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const Key('save_draft_button'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                          onPressed:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: false),
                          icon: const Icon(Icons.drafts_outlined),
                          label: const Text('Save as Draft'),
                        ),
                      ],
                    ),
                    medium: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('save_draft_button'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(160, 48),
                          ),
                          onPressed:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: false),
                          icon: const Icon(Icons.drafts_outlined),
                          label: const Text('Save as Draft'),
                        ),
                        const SizedBox(width: 16),
                        FilledButton.icon(
                          key: const Key('save_and_commit_button'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(180, 48),
                          ),
                          onPressed:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: true),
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
        ),
      ),
    );
  }
}
