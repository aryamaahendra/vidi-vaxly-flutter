import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/child_providers.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/ambiguous_write_timeout_dialog.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../models/visit_form_data.dart';
import '../providers/visits_providers.dart';
import '../widgets/facility_selector_section.dart';
import '../widgets/growth_measurement_section.dart';
import '../widgets/kipi_reporting_section.dart';
import '../widgets/visit_date_and_vitals_section.dart';
import '../widgets/visit_immunizations_checklist_card.dart';
import '../widgets/visit_patient_context_strip.dart';
import '../widgets/visit_summary_footer.dart';

/// Screen for recording a new clinical visit encounter (`/children/:id/visits/new`).
class NewVisitScreen extends ConsumerStatefulWidget {
  const NewVisitScreen({
    super.key,
    required this.childId,
    this.childMedicalRecordId,
  });

  final String childId;
  final String? childMedicalRecordId;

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
  bool _hasDuplicateDose = false;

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

  void _addCustomDose({
    required String vaccineId,
    required int doseNumber,
    String? lotBatch,
    required List<Vaccine> allVaccines,
  }) {
    final matchingVaccine = allVaccines
        .where((v) => v.id == vaccineId)
        .firstOrNull;
    final matchingSchedule = matchingVaccine?.doses
        .where((s) => s.doseNumber == doseNumber)
        .firstOrNull;

    setState(() {
      _administeredDoses.add(
        AdministeredDoseRowData(
          id: 'row_${_counter++}',
          vaccineId: vaccineId,
          doseNumber: doseNumber,
          vaccineDoseScheduleId: matchingSchedule?.id,
          lotBatch: lotBatch ?? '',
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

  bool _validateDuplicates() {
    final seen = <String>{};
    for (final d in _administeredDoses) {
      if (d.vaccineId != null) {
        final key = '${d.vaccineId}_${d.doseNumber}';
        if (seen.contains(key)) {
          _hasDuplicateDose = true;
          return false;
        }
        seen.add(key);
      }
    }
    _hasDuplicateDose = false;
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
                  context.l10n.visitCommitDialogTitle,
                  style: dialogStyle.titleTextStyle,
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.visitCommitDialogBody,
                  style: dialogStyle.bodyTextStyle,
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FButton(
                      variant: .outline,
                      onPress: () => Navigator.of(ctx).pop(false),
                      child: Text(context.l10n.commonCancel),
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
                      child: Text(context.l10n.visitCommitButton),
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

    final isWalkInLuar =
        widget.childId.isEmpty &&
        (widget.childMedicalRecordId?.isNotEmpty ?? false);
    final request = CreateVisitRequest(
      childId: widget.childId,
      childMedicalRecordId: isWalkInLuar ? widget.childMedicalRecordId : null,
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
    if (!mounted) return;

    if (result != null) {
      final isOfflineQueued =
          !ref.read(connectivityProvider).isEffectivelyOnline ||
          result.isLocalOnly;
      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => isOfflineQueued
              ? l10n.visitSavedToOutboxToast
              : commit
              ? l10n.visitCommittedSuccessToast
              : l10n.visitDraftSavedToast,
        ),
        icon: const Icon(RemixIcons.checkbox_circle_line),
        duration: const Duration(seconds: 4),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
      return;
    }

    if (ref.read(visitSubmissionProvider).error
        is AmbiguousWriteTimeoutException) {
      await showAmbiguousWriteTimeoutDialog(
        context,
        onSaveToOutbox: () async {
          final saved = await notifier.saveCreateToOutbox(request);
          if (!mounted || saved == null) return;
          showFToast(
            context: context,
            title: LocalizedText((l10n) => l10n.visitGenericSavedToOutboxToast),
            icon: const Icon(RemixIcons.checkbox_circle_line),
            duration: const Duration(seconds: 4),
          );
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          }
        },
        onRetry: () => _submit(commit: commit, isRetry: true),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWalkInLuar =
        widget.childId.isEmpty &&
        (widget.childMedicalRecordId?.isNotEmpty ?? false);
    // Data dependencies
    final childAsync = isWalkInLuar
        ? null
        : ref.watch(childDetailProvider(widget.childId));
    final user = ref.watch(currentUserProvider);
    final myFacilitiesAsync = ref.watch(myFacilitiesProvider);
    final allFacilitiesAsync = ref.watch(
      facilitiesProvider(const FacilityListQuery(pageSize: 1000)),
    );
    final vaccinesAsync = ref.watch(vaccinesCatalogProvider);
    final reactionTypesAsync = ref.watch(kipiReactionTypesCatalogProvider);
    final priorImmunizationsAsync = isWalkInLuar
        ? null
        : ref.watch(childPriorImmunizationsProvider(widget.childId));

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
    if ((isWalkInLuar || (childAsync?.hasValue ?? false)) &&
        facilities.isNotEmpty) {
      _setupDefaultFacility(facilities, childAsync?.value);
    }

    // Live Recommended Doses Query asOf selected visit date
    final asOfFormatted = toUtcMidnightIsoString(_visitDate);
    final recommendedDosesAsync = isWalkInLuar
        ? const AsyncValue<ImmunizationStatus>.loading()
        : ref.watch(
            visitRecommendedDosesProvider(
              RecommendedDosesQuery(
                childId: widget.childId,
                asOfDate: asOfFormatted,
              ),
            ),
          );

    final vaccinesList = vaccinesAsync.value ?? const [];
    final reactionTypesList = reactionTypesAsync.value ?? const [];
    final priorDosesList = priorImmunizationsAsync?.value ?? const [];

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
                    title: Text(context.l10n.visitNewTitle),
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
                  const SizedBox(height: 12),

                  // Patient context strip
                  if (isWalkInLuar)
                    AppAlertBanner(
                      tone: AppAlertTone.warning,
                      title: context.l10n.visitWalkInLuarTitle,
                      message: context.l10n.visitWalkInLuarMessage(
                        widget.childMedicalRecordId ?? '',
                      ),
                    )
                  else
                    VisitPatientContextStrip(childAsync: childAsync!),
                  const SizedBox(height: 16),

                  if (submissionState.hasError) ...[
                    AppAlertBanner(
                      key: const Key('submission_error_banner'),
                      tone: AppAlertTone.danger,
                      title: context.l10n.visitSubmissionFailedTitle,
                      message: localizeError(
                        submissionState.error!,
                        context.l10n,
                      ),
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
                        child: Text(context.l10n.commonRetry),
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

                  // 3. Unified Immunizations Checklist (Due + Off-Schedule)
                  VisitImmunizationsChecklistCard(
                    statusAsync: recommendedDosesAsync,
                    vaccines: vaccinesList,
                    selectedDoses: _administeredDoses,
                    duplicateError: _hasDuplicateDose
                        ? context.l10n.visitDuplicateDoseError
                        : null,
                    onToggleRecommended: (dose) =>
                        _onRecommendedDoseToggled(dose, vaccinesList),
                    onAddCustomDose:
                        ({required vaccineId, required doseNumber, lotBatch}) =>
                            _addCustomDose(
                              vaccineId: vaccineId,
                              doseNumber: doseNumber,
                              lotBatch: lotBatch,
                              allVaccines: vaccinesList,
                            ),
                    onRemoveDoseAt: _removeDoseRow,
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
                    priorImmunizationsAsync:
                        priorImmunizationsAsync ?? const AsyncValue.data([]),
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

                  // 7. Actions (Draft vs Commit)
                  VisitSummaryFooter(
                    disabled: hasNoFacilities || submissionState.isLoading,
                    onCommit: () => _submit(commit: true),
                    onSaveDraft: () => _submit(commit: false),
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
