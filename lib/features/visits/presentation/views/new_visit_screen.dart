import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/child_providers.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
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
      final confirmed = await showFDialog<bool>(
        context: context,
        builder: (ctx, style, animation) => FDialog(
          style: style,
          animation: animation,
          builder: (ctx, dialogStyle) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Commit Clinical Visit?',
                  style: dialogStyle.titleTextStyle,
                ),
                const SizedBox(height: 8),
                Text(
                  'Are you sure you want to commit this clinical visit? Committed visits cannot be edited.',
                  style: dialogStyle.bodyTextStyle,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FButton(
                      variant: .outline,
                      onPress: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FButton(
                      key: const Key('confirm_commit_dialog_button'),
                      style: .delta(
                        decoration: .delta([
                          .all(
                            .value(
                              BoxDecoration(
                                color: context.theme.colors.primary,
                                borderRadius: BorderRadius.circular(
                                  context.visualTokens.buttonRadius,
                                ),
                                border: Border.all(
                                  color: context.visualTokens.borderColor,
                                  width: context.visualTokens.borderWidth,
                                ),
                              ),
                            ),
                          ),
                        ]),
                      ),
                      onPress: () => Navigator.of(ctx).pop(true),
                      child: const Text('Commit Visit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      if (confirmed != true || !mounted) return;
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
      showFToast(
        context: context,
        title: Text(
          commit
              ? 'Clinical visit committed successfully.'
              : 'Visit draft saved.',
        ),
        icon: const Icon(FLucideIcons.circleCheck),
        duration: const Duration(seconds: 4),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: 8,
            bottom: context.floatingDockBottomPadding,
          ),
          child: ContentConstraint(
            maxWidth: 800,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FHeader.nested(
                    title: const Text('Record Clinical Visit'),
                    prefixes: [
                      FHeaderAction.back(
                        onPress: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                    suffixes: [
                      if (submissionState.isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: FCircularProgress(size: .sm),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (submissionState.hasError) ...[
                    AppAlertBanner(
                      key: const Key('submission_error_banner'),
                      tone: AppAlertTone.danger,
                      title: 'Submission Failed',
                      message: '${submissionState.error}',
                      action: FButton(
                        key: const Key('retry_submission_button'),
                        variant: .secondary,
                        size: .lg,
                        onPress: submissionState.isLoading
                            ? null
                            : () => _submit(
                                commit: _lastAttemptedCommit ?? false,
                                isRetry: true,
                              ),
                        child: const Text('Retry'),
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
                        FButton(
                          key: const Key('save_and_commit_button'),
                          size: .lg,
                          style: .delta(
                            decoration: .delta([
                              .all(
                                .value(
                                  BoxDecoration(
                                    color: context.theme.colors.primary,
                                    borderRadius: BorderRadius.circular(
                                      context.visualTokens.buttonRadius,
                                    ),
                                    border: Border.all(
                                      color: context.visualTokens.borderColor,
                                      width: context.visualTokens.borderWidth,
                                    ),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                          onPress:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: true),
                          prefix: const Icon(FLucideIcons.circleCheck),
                          child: const Text('Save & Commit Visit'),
                        ),
                        const SizedBox(height: 12),
                        FButton(
                          key: const Key('save_draft_button'),
                          variant: .outline,
                          size: .lg,
                          onPress:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: false),
                          prefix: const Icon(FLucideIcons.fileText),
                          child: const Text('Save as Draft'),
                        ),
                      ],
                    ),
                    medium: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        FButton(
                          key: const Key('save_draft_button'),
                          variant: .outline,
                          onPress:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: false),
                          prefix: const Icon(FLucideIcons.fileText),
                          child: const Text('Save as Draft'),
                        ),
                        const SizedBox(width: 16),
                        FButton(
                          key: const Key('save_and_commit_button'),
                          style: .delta(
                            decoration: .delta([
                              .all(
                                .value(
                                  BoxDecoration(
                                    color: context.theme.colors.primary,
                                    borderRadius: BorderRadius.circular(
                                      context.visualTokens.buttonRadius,
                                    ),
                                    border: Border.all(
                                      color: context.visualTokens.borderColor,
                                      width: context.visualTokens.borderWidth,
                                    ),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                          onPress:
                              (hasNoFacilities || submissionState.isLoading)
                              ? null
                              : () => _submit(commit: true),
                          prefix: const Icon(FLucideIcons.circleCheck),
                          child: const Text('Save & Commit Visit'),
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
