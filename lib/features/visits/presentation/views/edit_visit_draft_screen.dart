import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';

import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/ambiguous_write_timeout_dialog.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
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
  bool _lastAttemptedCommitAfterSave = false;
  bool _draftUpdatedForCommit = false;

  DateTime _visitDate = DateTime.now();
  bool _isDateEstimated = false;
  final _temperatureController = TextEditingController();

  final List<AdministeredDoseRowData> _administeredDoses = [];
  bool _hasDuplicateDose = false;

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

  Future<void> _submitChanges({
    required bool commitAfterSave,
    bool isRetry = false,
  }) async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!_validateDuplicates()) {
      setState(() {});
      return;
    }

    if (!isRetry) {
      _draftUpdatedForCommit = false;
    }
    _lastAttemptedCommitAfterSave = commitAfterSave;

    if (commitAfterSave && !isRetry) {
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
                      key: const Key('confirm_commit_draft_dialog_button'),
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
    Visit? updated;
    if (!_draftUpdatedForCommit) {
      updated = await notifier.updateDraft(
        widget.visitId,
        updateRequest,
        childId: widget.childId,
      );
      if (!mounted) return;

      if (updated == null) {
        if (ref.read(visitSubmissionProvider).error
            is AmbiguousWriteTimeoutException) {
          await showAmbiguousWriteTimeoutDialog(
            context,
            onSaveToOutbox: () async {
              final saved = await notifier.saveUpdateToOutbox(
                widget.visitId,
                updateRequest,
                childId: widget.childId,
              );
              if (!mounted || saved == null) return;
              if (commitAfterSave) {
                final committedOutbox = await notifier.saveCommitToOutbox(
                  widget.visitId,
                  childId: widget.childId,
                );
                if (!mounted || committedOutbox == null) return;
              }
              showFToast(
                context: context,
                title: LocalizedText(
                  (l10n) => l10n.visitGenericSavedToOutboxToast,
                ),
                icon: const Icon(RemixIcons.checkbox_circle_line),
                duration: const Duration(seconds: 4),
              );
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            onRetry: () =>
                _submitChanges(commitAfterSave: commitAfterSave, isRetry: true),
          );
        }
        return;
      }
      _draftUpdatedForCommit = true;
    }

    if (commitAfterSave) {
      await _commitDraftOnly();
    } else {
      final isOfflineQueued =
          !ref.read(connectivityProvider).isEffectivelyOnline ||
          (updated?.isLocalOnly ?? false);
      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => isOfflineQueued
              ? l10n.visitSavedToOutboxToast
              : l10n.visitDraftUpdatedToast,
        ),
        icon: const Icon(RemixIcons.checkbox_circle_line),
        duration: const Duration(seconds: 4),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _commitDraftOnly() async {
    final notifier = ref.read(visitSubmissionProvider.notifier);
    final committed = await notifier.commitDraft(
      widget.visitId,
      childId: widget.childId,
    );
    if (!mounted) return;
    if (committed != null) {
      final isOfflineQueued =
          !ref.read(connectivityProvider).isEffectivelyOnline ||
          committed.isLocalOnly;
      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => isOfflineQueued
              ? l10n.visitCommitQueuedToast
              : l10n.visitCommittedSuccessToast,
        ),
        icon: const Icon(RemixIcons.checkbox_circle_line),
        duration: const Duration(seconds: 4),
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } else if (ref.read(visitSubmissionProvider).error
        is AmbiguousWriteTimeoutException) {
      await showAmbiguousWriteTimeoutDialog(
        context,
        onSaveToOutbox: () async {
          final saved = await notifier.saveCommitToOutbox(
            widget.visitId,
            childId: widget.childId,
          );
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
        onRetry: _commitDraftOnly,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    final visitDetailAsync = ref.watch(visitDetailProvider(widget.visitId));
    final vaccinesAsync = ref.watch(vaccinesCatalogProvider);
    final reactionTypesAsync = ref.watch(kipiReactionTypesCatalogProvider);
    final priorImmunizationsAsync = ref.watch(
      childPriorImmunizationsProvider(widget.childId),
    );
    final submissionState = ref.watch(visitSubmissionProvider);

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: visitDetailAsync.when(
          loading: () => const Center(
            key: Key('edit_visit_loading_indicator'),
            child: FCircularProgress(),
          ),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    RemixIcons.error_warning_line,
                    size: 48,
                    color: tokens.crimson,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    context.l10n.visitEditLoadErrorTitle,
                    style: AppTheme.displayTextStyle(context, fontSize: 18),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    localizeError(error, context.l10n),
                    textAlign: TextAlign.center,
                    style: context.theme.typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FButton(
                    key: const Key('edit_visit_retry_load_button'),
                    variant: .secondary,
                    size: .lg,
                    onPress: () =>
                        ref.invalidate(visitDetailProvider(widget.visitId)),
                    child: Text(context.l10n.commonRetry),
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
                        RemixIcons.lock_line,
                        size: 56,
                        color: tokens.crimson,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.l10n.visitCommittedLockedTitle,
                        style: AppTheme.displayTextStyle(context, fontSize: 20),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.visitCommittedLockedBody,
                        textAlign: TextAlign.center,
                        style: context.theme.typography.body.sm.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FButton(
                        key: const Key('return_to_child_detail_button'),
                        size: .lg,
                        onPress: () => context.pop(),
                        child: Text(context.l10n.visitReturnToChildDetails),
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
                        title: Text(context.l10n.visitEditDraftTitle),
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
                          key: const Key('draft_submission_error_banner'),
                          tone: AppAlertTone.danger,
                          title: context.l10n.visitUpdateFailedTitle,
                          message: localizeError(
                            submissionState.error!,
                            context.l10n,
                          ),
                          action: FButton(
                            key: const Key('retry_draft_update_button'),
                            variant: .secondary,
                            size: .lg,
                            onPress: submissionState.isLoading
                                ? null
                                : () => _submitChanges(
                                    commitAfterSave:
                                        _lastAttemptedCommitAfterSave,
                                    isRetry: true,
                                  ),
                            child: Text(context.l10n.commonRetry),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Read-only Facility banner (encounters belong to facility where opened)
                      AppSurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              RemixIcons.hospital_line,
                              color: tokens.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.visitFacilityReadonlyLabel,
                                    style: context.theme.typography.body.xs
                                        .copyWith(color: tokens.inkMuted),
                                  ),
                                  Text(
                                    visit.facility.name,
                                    style: AppTheme.displayTextStyle(
                                      context,
                                      fontSize: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                        duplicateError: _hasDuplicateDose
                            ? context.l10n.visitDuplicateDoseError
                            : null,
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
                            FButton(
                              key: const Key('save_changes_button'),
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
                                          color:
                                              context.visualTokens.borderColor,
                                          width:
                                              context.visualTokens.borderWidth,
                                        ),
                                      ),
                                    ),
                                  ),
                                ]),
                              ),
                              onPress: submissionState.isLoading
                                  ? null
                                  : () =>
                                        _submitChanges(commitAfterSave: false),
                              prefix: const Icon(RemixIcons.save_line),
                              child: Text(context.l10n.editChildSaveChanges),
                            ),
                            const SizedBox(height: 12),
                            FButton(
                              key: const Key('save_and_commit_draft_button'),
                              variant: .secondary,
                              size: .lg,
                              style: .delta(
                                decoration: .delta([
                                  .all(
                                    .value(
                                      BoxDecoration(
                                        color: context.theme.colors.secondary,
                                        borderRadius: BorderRadius.circular(
                                          context.visualTokens.buttonRadius,
                                        ),
                                        border: Border.all(
                                          color:
                                              context.visualTokens.borderColor,
                                          width:
                                              context.visualTokens.borderWidth,
                                        ),
                                      ),
                                    ),
                                  ),
                                ]),
                              ),
                              onPress: submissionState.isLoading
                                  ? null
                                  : () => _submitChanges(commitAfterSave: true),
                              prefix: const Icon(
                                RemixIcons.checkbox_circle_line,
                              ),
                              child: Text(
                                context.l10n.visitSaveAndCommitButton,
                              ),
                            ),
                          ],
                        ),
                        medium: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Flexible(
                              child: FButton(
                                key: const Key('save_changes_button'),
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
                                            color: context
                                                .visualTokens
                                                .borderColor,
                                            width: context
                                                .visualTokens
                                                .borderWidth,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ]),
                                ),
                                onPress: submissionState.isLoading
                                    ? null
                                    : () => _submitChanges(
                                        commitAfterSave: false,
                                      ),
                                prefix: const Icon(RemixIcons.save_line),
                                child: Flexible(
                                  child: Text(
                                    context.l10n.editChildSaveChanges,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Flexible(
                              child: FButton(
                                key: const Key('save_and_commit_draft_button'),
                                variant: .secondary,
                                style: .delta(
                                  decoration: .delta([
                                    .all(
                                      .value(
                                        BoxDecoration(
                                          color: context.theme.colors.secondary,
                                          borderRadius: BorderRadius.circular(
                                            context.visualTokens.buttonRadius,
                                          ),
                                          border: Border.all(
                                            color: context
                                                .visualTokens
                                                .borderColor,
                                            width: context
                                                .visualTokens
                                                .borderWidth,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ]),
                                ),
                                onPress: submissionState.isLoading
                                    ? null
                                    : () =>
                                          _submitChanges(commitAfterSave: true),
                                prefix: const Icon(
                                  RemixIcons.checkbox_circle_line,
                                ),
                                child: Flexible(
                                  child: Text(
                                    context.l10n.visitSaveAndCommitButton,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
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
