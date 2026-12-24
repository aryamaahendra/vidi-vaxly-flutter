import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/uuid_utils.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_guardian_input.dart';
import '../../../../shared/models/child_registration_result.dart';
import '../../../../shared/models/create_child_request.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/models/wilayah.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/ambiguous_write_timeout_dialog.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_segmented_control.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/utils/clinical_validators.dart';
import '../providers/children_providers.dart';
import '../widgets/register_child_dialogs.dart';

/// Screen for registering a new child with an accompanying guardian (`/children/new`),
/// matching ChildFormPage.tsx (mode: 'create').
class RegisterChildScreen extends ConsumerStatefulWidget {
  const RegisterChildScreen({super.key});

  @override
  ConsumerState<RegisterChildScreen> createState() =>
      _RegisterChildScreenState();
}

class _RegisterChildScreenState extends ConsumerState<RegisterChildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  // Anchor keys and focus nodes for revealing the first validation/submission error.
  final _errorBannerKey = GlobalKey();
  final _childNameKey = GlobalKey();
  final _dobKey = GlobalKey();
  final _childWilayahKey = GlobalKey();
  final _guardianNameKey = GlobalKey();
  final _guardianNikKey = GlobalKey();
  final _guardianPhoneKey = GlobalKey();
  final _guardianWilayahKey = GlobalKey();

  final _childNameFocus = FocusNode();
  final _guardianNameFocus = FocusNode();
  final _guardianNikFocus = FocusNode();
  final _guardianPhoneFocus = FocusNode();

  // Child Form Controllers
  final _childNameController = TextEditingController();
  final _childNikController = TextEditingController();
  final _placeOfBirthController = TextEditingController();
  final _disabilitiesController = TextEditingController();
  final _contraindicationsController = TextEditingController();

  DateTime? _dateOfBirth;
  ChildSex _sex = ChildSex.female;
  ChildBloodType? _bloodType;
  String? _childWilayahId;

  // Guardian Form Controllers
  ChildRelationshipType _guardianRelationship = ChildRelationshipType.mother;
  final _guardianNameController = TextEditingController();
  final _guardianNikController = TextEditingController();
  final _guardianPhoneController = TextEditingController();
  final _guardianAddressController = TextEditingController();

  bool _sameWilayahAsChild = true;
  String? _guardianWilayahId;

  bool _isSubmitting = false;
  bool _hasUserEdited = false;
  // Snapshot of the last validated request, reused when resolving guardian conflicts or timeouts.
  CreateChildRequest? _pendingValidatedRequest;
  // Preserved across ambiguous-timeout retries and Save to Outbox fallback.
  String? _pendingIdempotencyKey;
  // Resolve the message on rebuild because tabs retain state across locale changes.
  String Function(AppLocalizations)? _errorMessage;

  @override
  void initState() {
    super.initState();
    for (final c in [
      _childNameController,
      _childNikController,
      _placeOfBirthController,
      _disabilitiesController,
      _contraindicationsController,
      _guardianNameController,
      _guardianNikController,
      _guardianPhoneController,
      _guardianAddressController,
    ]) {
      c.addListener(_markDirty);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prefillFacilityCatchmentWilayah();
    });
  }

  void _markDirty() {
    if (!_hasUserEdited && mounted) {
      setState(() => _hasUserEdited = true);
    }
  }

  bool get _isDirty {
    return _hasUserEdited ||
        _dateOfBirth != null ||
        _bloodType != null ||
        _sex != ChildSex.female ||
        _guardianRelationship != ChildRelationshipType.mother ||
        !_sameWilayahAsChild;
  }

  void _scrollToTarget(GlobalKey key, {FocusNode? focusNode}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 250),
          alignment: 0.15,
        );
      } else if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
      focusNode?.requestFocus();
    });
  }

  void _prefillFacilityCatchmentWilayah() {
    final user = ref.read(currentUserProvider);
    final primaryFacility =
        user?.facilities.where((f) => f.active).firstOrNull ??
        user?.facilities.firstOrNull;
    if (primaryFacility == null) return;

    final facilityWilayah = primaryFacility.wilayah;
    final catchmentWilayahId = primaryFacility.wilayahId ?? facilityWilayah?.id;

    final searchCode = facilityWilayah?.code.trim().isNotEmpty == true
        ? facilityWilayah!.code.trim()
        : null;
    final searchName = facilityWilayah?.name.trim().isNotEmpty == true
        ? facilityWilayah!.name.trim()
        : null;

    final WilayahLevel targetLevel;
    if (facilityWilayah?.level != null &&
        facilityWilayah!.level!.trim().isNotEmpty) {
      targetLevel = WilayahLevel.fromString(facilityWilayah.level!);
    } else if (primaryFacility.type == FacilityType.puskesmas) {
      targetLevel = WilayahLevel.kecamatan;
    } else {
      targetLevel = WilayahLevel.desaKelurahan;
    }

    if ((catchmentWilayahId != null && catchmentWilayahId.isNotEmpty) ||
        searchCode != null ||
        searchName != null) {
      ref
          .read(wilayahCascadeFamily('child_domicile').notifier)
          .prefillFromWilayahId(
            catchmentWilayahId,
            searchCode: searchCode,
            searchName: searchName,
            level: targetLevel,
          );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _childNameFocus.dispose();
    _guardianNameFocus.dispose();
    _guardianNikFocus.dispose();
    _guardianPhoneFocus.dispose();

    _childNameController.dispose();
    _childNikController.dispose();
    _placeOfBirthController.dispose();
    _disabilitiesController.dispose();
    _contraindicationsController.dispose();

    _guardianNameController.dispose();
    _guardianNikController.dispose();
    _guardianPhoneController.dispose();
    _guardianAddressController.dispose();
    super.dispose();
  }

  Future<void> _onBack() async {
    if (_isSubmitting) return;
    if (_isDirty) {
      final discard = await showDiscardRegistrationDialog(context);
      if (discard != true || !mounted) return;
    }
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/children');
    }
  }

  void _focusFirstInvalidField() {
    final l10n = context.l10n;
    if (_childNameController.text.trim().isEmpty) {
      _scrollToTarget(_childNameKey, focusNode: _childNameFocus);
    } else if (_guardianNameController.text.trim().isEmpty) {
      _scrollToTarget(_guardianNameKey, focusNode: _guardianNameFocus);
    } else if (ClinicalValidators.validateNik(
          _guardianNikController.text.trim(),
          l10n: l10n,
        ) !=
        null) {
      _scrollToTarget(_guardianNikKey, focusNode: _guardianNikFocus);
    } else if (_guardianPhoneController.text.trim().isEmpty) {
      _scrollToTarget(_guardianPhoneKey, focusNode: _guardianPhoneFocus);
    } else {
      _scrollToTarget(_childNameKey);
    }
  }

  Future<void> _submit({
    String? linkExistingGuardianId,
    bool forceOutbox = false,
    bool preserveIdempotencyKey = false,
  }) async {
    if (_isSubmitting) return;
    setState(() {
      _errorMessage = null;
    });

    final CreateChildRequest childRequest;

    if (linkExistingGuardianId != null && _pendingValidatedRequest != null) {
      // Reuse the validated snapshot so edits cannot drift during conflict linking.
      final snapshot = _pendingValidatedRequest!;
      childRequest = CreateChildRequest(
        name: snapshot.name,
        nik: snapshot.nik,
        dateOfBirth: snapshot.dateOfBirth,
        sex: snapshot.sex,
        placeOfBirth: snapshot.placeOfBirth,
        bloodType: snapshot.bloodType,
        disability: snapshot.disability,
        contraindicationNotes: snapshot.contraindicationNotes,
        wilayahId: snapshot.wilayahId,
        guardian: ChildGuardianInput(
          guardianProfileId: linkExistingGuardianId,
          relationshipType: snapshot.guardian.relationshipType,
        ),
      );
      if (!preserveIdempotencyKey || _pendingIdempotencyKey == null) {
        _pendingIdempotencyKey = UuidUtils.v4();
      }
    } else if (forceOutbox && _pendingValidatedRequest != null) {
      childRequest = _pendingValidatedRequest!;
      _pendingIdempotencyKey ??= UuidUtils.v4();
    } else {
      if (!_formKey.currentState!.validate()) {
        _focusFirstInvalidField();
        return;
      }

      if (_dateOfBirth == null) {
        setState(() {
          _errorMessage = (strings) => strings.childFormDobRequired;
        });
        _scrollToTarget(_dobKey);
        return;
      }

      final childWilayahState = ref.read(
        wilayahCascadeFamily('child_domicile'),
      );
      if (!childWilayahState.isComplete ||
          childWilayahState.leafWilayahId == null) {
        setState(() {
          _errorMessage = (strings) => strings.childFormDomicileRequired;
        });
        _scrollToTarget(_childWilayahKey);
        return;
      }
      _childWilayahId = childWilayahState.leafWilayahId;

      if (!_sameWilayahAsChild) {
        final guardianWilayahState = ref.read(
          wilayahCascadeFamily('guardian_domicile'),
        );
        if (!guardianWilayahState.isComplete ||
            guardianWilayahState.leafWilayahId == null) {
          setState(() {
            _errorMessage = (strings) =>
                strings.childFormGuardianDomicileRequired;
          });
          _scrollToTarget(_guardianWilayahKey);
          return;
        }
        _guardianWilayahId = guardianWilayahState.leafWilayahId;
      } else {
        _guardianWilayahId = _childWilayahId;
      }

      final guardianInput = linkExistingGuardianId != null
          ? ChildGuardianInput(
              guardianProfileId: linkExistingGuardianId,
              relationshipType: _guardianRelationship,
            )
          : ChildGuardianInput(
              relationshipType: _guardianRelationship,
              name: _guardianNameController.text.trim(),
              nik: _guardianNikController.text.trim(),
              phone: _guardianPhoneController.text.trim(),
              address: _guardianAddressController.text.trim().isNotEmpty
                  ? _guardianAddressController.text.trim()
                  : null,
              wilayahId: _guardianWilayahId,
            );

      childRequest = CreateChildRequest(
        name: _childNameController.text.trim(),
        nik: _childNikController.text.trim().isNotEmpty
            ? _childNikController.text.trim()
            : null,
        dateOfBirth: _dateOfBirth!,
        sex: _sex,
        placeOfBirth: _placeOfBirthController.text.trim().isNotEmpty
            ? _placeOfBirthController.text.trim()
            : null,
        bloodType: _bloodType,
        disability: _disabilitiesController.text.trim().isNotEmpty
            ? _disabilitiesController.text.trim()
            : null,
        contraindicationNotes:
            _contraindicationsController.text.trim().isNotEmpty
            ? _contraindicationsController.text.trim()
            : null,
        wilayahId: _childWilayahId!,
        guardian: guardianInput,
      );
      _pendingValidatedRequest = childRequest;
      if (!preserveIdempotencyKey || _pendingIdempotencyKey == null) {
        _pendingIdempotencyKey = UuidUtils.v4();
      }
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final result = await ref
          .read(childActionsControllerProvider)
          .registerChild(
            childRequest,
            forceOutbox: forceOutbox,
            idempotencyKey: _pendingIdempotencyKey,
          );

      if (!mounted) return;

      switch (result) {
        case ChildRegistrationSuccess(:final child):
          _pendingValidatedRequest = null;
          _pendingIdempotencyKey = null;
          final isQueuedOffline =
              child.isProvisional ||
              forceOutbox ||
              !ref.read(connectivityProvider).isEffectivelyOnline;
          showFToast(
            context: context,
            title: LocalizedText(
              (l10n) => isQueuedOffline
                  ? l10n.childFormSavedOutbox(child.name)
                  : l10n.childFormRegisteredSuccess(
                      child.name,
                      child.medicalRecordId,
                    ),
            ),
            icon: const Icon(RemixIcons.check_line),
          );
          context.pushReplacement('/children/${child.id}');

        case ChildRegistrationGuardianConflict(:final guardianProfileId):
          showGuardianConflictDialog(
            context,
            onLinkExisting: () =>
                _submit(linkExistingGuardianId: guardianProfileId),
          );

        case ChildRegistrationDuplicateNikConflict(:final medicalRecordId):
          showDuplicateChildNikDialog(
            context,
            medicalRecordId: medicalRecordId,
            onOpenExisting: () =>
                _openExistingChildFromConflict(medicalRecordId),
          );
      }
    } on AmbiguousWriteTimeoutException {
      if (!mounted) return;
      _showAmbiguousTimeoutDialog(
        linkExistingGuardianId: linkExistingGuardianId,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = (strings) => localizeError(e, strings);
      });
      _scrollToTarget(_errorBannerKey);
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showAmbiguousTimeoutDialog({String? linkExistingGuardianId}) {
    showAmbiguousWriteTimeoutDialog(
      context,
      onSaveToOutbox: () => _submit(
        forceOutbox: true,
        preserveIdempotencyKey: true,
        linkExistingGuardianId: linkExistingGuardianId,
      ),
      onRetry: () => _submit(
        preserveIdempotencyKey: true,
        linkExistingGuardianId: linkExistingGuardianId,
      ),
    );
  }

  Future<void> _openExistingChildFromConflict(String medicalRecordId) async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final repository = ref.read(childrenRepositoryProvider);
      final triage = await repository.lookupTriage(medicalRecordId);
      if (!mounted) return;

      if (triage != null && triage.id.isNotEmpty) {
        context.push('/children/${triage.id}');
      } else {
        setState(() {
          _errorMessage = (strings) =>
              strings.childFormOpenExistingFailed(medicalRecordId);
        });
        _scrollToTarget(_errorBannerKey);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = (strings) =>
            strings.childFormOpenExistingFailed(medicalRecordId);
      });
      _scrollToTarget(_errorBannerKey);
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return PopScope(
      canPop: !_isDirty || _isSubmitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _onBack();
        }
      },
      child: FScaffold(
        childPad: false,
        child: SafeArea(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              context.floatingDockBottomPadding,
            ),
            child: ContentConstraint(
              maxWidth: 800,
              padding: EdgeInsets.zero,
              child: AbsorbPointer(
                absorbing: _isSubmitting,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Semantics(
                            button: true,
                            label: l10n.childFormCancelGoBack,
                            child: FTappable(
                              key: const Key('register_child_back_button'),
                              onPress: _onBack,
                              builder: (_, _, child) => child!,
                              child: Container(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  RemixIcons.arrow_left_line,
                                  size: 20,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              l10n.homeQuickActionRegisterChild,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.displayTextStyle(
                                context,
                                fontSize: typography.body.xl.fontSize,
                                color: tokens.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      if (_errorMessage != null) ...[
                        Container(
                          key: _errorBannerKey,
                          child: AppAlertBanner(
                            key: const Key('register_child_error_banner'),
                            tone: AppAlertTone.danger,
                            message: _errorMessage!(context.l10n),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Section 1: Child Demographics
                      AppSurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.childFormDemographicsSection,
                              style: AppTheme.displayTextStyle(
                                context,
                                fontSize: typography.body.lg.fontSize,
                                color: tokens.ink,
                              ),
                            ),
                            const SizedBox(height: 14),

                            Container(
                              key: _childNameKey,
                              child: FTextFormField(
                                key: const Key('child_full_name_field'),
                                control: FTextFieldControl.managed(
                                  controller: _childNameController,
                                ),
                                focusNode: _childNameFocus,
                                label: Text(l10n.childFormFullNameLabel),
                                hint: l10n.childFormFullNameHint,
                                textInputAction: TextInputAction.next,
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? l10n.childFormFullNameRequired
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 14),

                            LayoutBuilder(
                              builder: (context, constraints) {
                                final twoCols = constraints.maxWidth >= 720;
                                final nikField = FTextFormField(
                                  key: const Key('child_nik_field'),
                                  control: FTextFieldControl.managed(
                                    controller: _childNikController,
                                  ),
                                  label: Text(l10n.childFormNikLabel),
                                  hint: l10n.childFormOptionalHint,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
                                  validator: (v) =>
                                      ClinicalValidators.validateNik(
                                        v,
                                        l10n: l10n,
                                        required: false,
                                      ),
                                );
                                final dobField = Container(
                                  key: _dobKey,
                                  child: AppDatePickerField(
                                    key: const Key('child_dob_picker'),
                                    label: l10n.childFormDobLabel,
                                    value: _dateOfBirth,
                                    onChanged: (picked) {
                                      setState(() {
                                        _hasUserEdited = true;
                                        _dateOfBirth = picked == null
                                            ? null
                                            : DateTime.utc(
                                                picked.year,
                                                picked.month,
                                                picked.day,
                                              );
                                      });
                                    },
                                  ),
                                );

                                if (twoCols) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: nikField),
                                      const SizedBox(width: 12),
                                      Expanded(child: dobField),
                                    ],
                                  );
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    nikField,
                                    const SizedBox(height: 14),
                                    dobField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),

                            Text(
                              l10n.childFormSexLabel,
                              style: typography.body.xs.copyWith(
                                color: tokens.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AppSegmentedControl<ChildSex>(
                              options: [
                                AppSegmentOption(
                                  value: ChildSex.male,
                                  label: ChildSex.male.localizedLabel(l10n),
                                ),
                                AppSegmentOption(
                                  value: ChildSex.female,
                                  label: ChildSex.female.localizedLabel(l10n),
                                ),
                              ],
                              selected: _sex,
                              onChanged: (val) => setState(() => _sex = val),
                            ),
                            const SizedBox(height: 14),

                            LayoutBuilder(
                              builder: (context, constraints) {
                                final twoCols = constraints.maxWidth >= 340;
                                final pobField = FTextFormField(
                                  key: const Key('child_pob_field'),
                                  control: FTextFieldControl.managed(
                                    controller: _placeOfBirthController,
                                  ),
                                  label: Text(l10n.childFormPlaceOfBirthLabel),
                                  hint: l10n.childFormOptionalHint,
                                  textInputAction: TextInputAction.next,
                                );

                                final bloodField = FSelect<ChildBloodType?>(
                                  key: ValueKey(
                                    'child_blood_type_dropdown_${l10n.localeName}',
                                  ),
                                  label: Text(l10n.childFormBloodTypeLabel),
                                  hint: l10n.childFormBloodTypeUnknown,
                                  control: FSelectControl.lifted(
                                    value: _bloodType,
                                    onChange: (val) =>
                                        setState(() => _bloodType = val),
                                  ),
                                  items: {
                                    l10n.childFormBloodTypeUnknown: null,
                                    'A': ChildBloodType.a,
                                    'B': ChildBloodType.b,
                                    'AB': ChildBloodType.ab,
                                    'O': ChildBloodType.o,
                                  },
                                );

                                if (twoCols) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: pobField),
                                      const SizedBox(width: 12),
                                      Expanded(child: bloodField),
                                    ],
                                  );
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    pobField,
                                    const SizedBox(height: 14),
                                    bloodField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),

                            FTextFormField(
                              key: const Key('child_disabilities_field'),
                              control: FTextFieldControl.managed(
                                controller: _disabilitiesController,
                              ),
                              label: Text(l10n.childFormDisabilityLabel),
                              hint: l10n.childFormDisabilityHint,
                              maxLines: 2,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 14),

                            FTextFormField(
                              key: const Key('child_contraindications_field'),
                              control: FTextFieldControl.managed(
                                controller: _contraindicationsController,
                              ),
                              label: Text(l10n.childFormContraindicationsLabel),
                              hint: l10n.childFormContraindicationsHint,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 14),
                            Container(height: 1, color: tokens.divider),
                            const SizedBox(height: 14),

                            Container(
                              key: _childWilayahKey,
                              child: CascadingWilayahPicker(
                                scope: 'child_domicile',
                                keyPrefix: 'child_wilayah_picker_',
                                labelText: l10n.childFormDomicileLabel,
                                onChanged: (wilayah) {
                                  _childWilayahId = wilayah?.id;
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section 2: Primary Guardian
                      AppSurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.childFormGuardianSection,
                              style: AppTheme.displayTextStyle(
                                context,
                                fontSize: typography.body.lg.fontSize,
                                color: tokens.ink,
                              ),
                            ),
                            const SizedBox(height: 14),

                            FSelect<ChildRelationshipType>(
                              key: ValueKey(
                                'guardian_relationship_dropdown_${l10n.localeName}',
                              ),
                              label: Text(l10n.childFormGuardianRelationship),
                              control: FSelectControl.lifted(
                                value: _guardianRelationship,
                                onChange: (val) {
                                  if (val != null) {
                                    setState(() => _guardianRelationship = val);
                                  }
                                },
                              ),
                              items: {
                                for (final r in ChildRelationshipType.values)
                                  r.localizedLabel(l10n): r,
                              },
                            ),
                            const SizedBox(height: 14),

                            Container(
                              key: _guardianNameKey,
                              child: FTextFormField(
                                key: const Key('guardian_full_name_field'),
                                control: FTextFieldControl.managed(
                                  controller: _guardianNameController,
                                ),
                                focusNode: _guardianNameFocus,
                                label: Text(
                                  l10n.childFormGuardianFullNameLabel,
                                ),
                                hint: l10n.childFormGuardianFullNameHint,
                                textInputAction: TextInputAction.next,
                                validator: (v) => v == null || v.trim().isEmpty
                                    ? l10n.childFormGuardianFullNameRequired
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 14),

                            LayoutBuilder(
                              builder: (context, constraints) {
                                final twoCols = constraints.maxWidth >= 720;
                                final nikField = Container(
                                  key: _guardianNikKey,
                                  child: FTextFormField(
                                    key: const Key('guardian_nik_field'),
                                    control: FTextFieldControl.managed(
                                      controller: _guardianNikController,
                                    ),
                                    focusNode: _guardianNikFocus,
                                    label: Text(l10n.childFormGuardianNikLabel),
                                    hint: l10n.childFormGuardianNikHint,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    validator: (v) {
                                      final text = v?.trim() ?? '';
                                      if (text.isEmpty) {
                                        return l10n
                                            .childFormGuardianNikRequired;
                                      }
                                      return ClinicalValidators.validateNik(
                                        text,
                                        l10n: l10n,
                                      );
                                    },
                                  ),
                                );

                                final phoneField = Container(
                                  key: _guardianPhoneKey,
                                  child: FTextFormField(
                                    key: const Key('guardian_phone_field'),
                                    control: FTextFieldControl.managed(
                                      controller: _guardianPhoneController,
                                    ),
                                    focusNode: _guardianPhoneFocus,
                                    label: Text(
                                      l10n.childFormGuardianPhoneLabel,
                                    ),
                                    hint: '0812-xxxx-xxxx',
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                        ? l10n.childFormGuardianPhoneRequired
                                        : null,
                                  ),
                                );

                                if (twoCols) {
                                  return Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(child: nikField),
                                      const SizedBox(width: 12),
                                      Expanded(child: phoneField),
                                    ],
                                  );
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    nikField,
                                    const SizedBox(height: 14),
                                    phoneField,
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 14),

                            FTextFormField(
                              key: const Key('guardian_address_field'),
                              control: FTextFieldControl.managed(
                                controller: _guardianAddressController,
                              ),
                              label: Text(l10n.childFormGuardianAddressLabel),
                              hint: l10n.childFormGuardianAddressHint,
                              maxLines: 2,
                            ),
                            const SizedBox(height: 14),

                            FCheckbox(
                              key: const Key('same_wilayah_checkbox'),
                              label: Text(l10n.childFormSameWilayahLabel),
                              value: _sameWilayahAsChild,
                              onChange: (val) =>
                                  setState(() => _sameWilayahAsChild = val),
                            ),

                            if (!_sameWilayahAsChild) ...[
                              const SizedBox(height: 14),
                              Container(height: 1, color: tokens.divider),
                              const SizedBox(height: 14),
                              Container(
                                key: _guardianWilayahKey,
                                child: CascadingWilayahPicker(
                                  scope: 'guardian_domicile',
                                  keyPrefix: 'guardian_wilayah_picker_',
                                  labelText:
                                      l10n.childFormGuardianDomicileLabel,
                                  onChanged: (wilayah) {
                                    _guardianWilayahId = wilayah?.id;
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      FButton(
                        key: const Key('register_child_submit_button'),
                        size: FButtonSizeVariant.lg,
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
                        onPress: _isSubmitting ? null : () => _submit(),
                        prefix: _isSubmitting
                            ? const FCircularProgress()
                            : const Icon(RemixIcons.check_line, size: 16),
                        child: Text(
                          _isSubmitting
                              ? l10n.childFormRegistering
                              : l10n.homeQuickActionRegisterChild,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
