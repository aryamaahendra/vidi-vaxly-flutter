import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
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
  // Resolve the message on rebuild because tabs retain state across locale changes.
  String Function(AppLocalizations)? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _prefillFacilityCatchmentWilayah();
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

  void _onBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/children');
    }
  }

  Future<void> _submit({
    String? linkExistingGuardianId,
    bool forceOutbox = false,
  }) async {
    setState(() {
      _errorMessage = null;
    });

    if (linkExistingGuardianId == null) {
      if (!_formKey.currentState!.validate()) {
        return;
      }

      if (_dateOfBirth == null) {
        setState(() {
          _errorMessage = (strings) => strings.childFormDobRequired;
        });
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
          return;
        }
        _guardianWilayahId = guardianWilayahState.leafWilayahId;
      } else {
        _guardianWilayahId = _childWilayahId;
      }
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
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

      final childRequest = CreateChildRequest(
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

      final result = await ref
          .read(childActionsControllerProvider)
          .registerChild(childRequest, forceOutbox: forceOutbox);

      if (!mounted) return;

      switch (result) {
        case ChildRegistrationSuccess(:final child):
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
            icon: const Icon(FLucideIcons.check),
          );
          context.pushReplacement('/children/${child.id}');

        case ChildRegistrationGuardianConflict(
          :final guardianProfileId,
          :final message,
        ):
          _showGuardianConflictDialog(guardianProfileId, message);

        case ChildRegistrationDuplicateNikConflict(
          :final medicalRecordId,
          :final message,
        ):
          _showDuplicateChildNikDialog(medicalRecordId, message);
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
        linkExistingGuardianId: linkExistingGuardianId,
      ),
      onRetry: () => _submit(linkExistingGuardianId: linkExistingGuardianId),
    );
  }

  void _showGuardianConflictDialog(
    String guardianProfileId,
    String serverMessage,
  ) {
    showFDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext, style, animation) {
        final tokens = dialogContext.visualTokens;
        return FDialog(
          key: const Key('guardian_conflict_dialog'),
          animation: animation,
          builder: (context, style) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      FLucideIcons.alertTriangle,
                      size: 20,
                      color: tokens.crimson,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.childFormExistingGuardianTitle,
                            style: style.titleTextStyle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.childFormExistingGuardianBody,
                            style: style.bodyTextStyle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FButton(
                      key: const Key('guardian_conflict_confirm_button'),
                      onPress: () {
                        Navigator.of(dialogContext).pop();
                        _submit(linkExistingGuardianId: guardianProfileId);
                      },
                      child: Text(context.l10n.childFormLinkExistingGuardian),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      key: const Key('guardian_conflict_cancel_button'),
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: Text(context.l10n.commonCancel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showDuplicateChildNikDialog(
    String medicalRecordId,
    String serverMessage,
  ) {
    showFDialog<void>(
      context: context,
      builder: (dialogContext, style, animation) {
        final tokens = dialogContext.visualTokens;
        return FDialog(
          key: const Key('duplicate_child_nik_dialog'),
          animation: animation,
          builder: (context, style) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      FLucideIcons.alertTriangle,
                      size: 20,
                      color: tokens.crimson,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.childFormDuplicateNikTitle,
                            style: style.titleTextStyle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.childFormDuplicateNikBody(
                              medicalRecordId,
                            ),
                            style: style.bodyTextStyle,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FButton(
                      key: const Key('open_existing_child_button'),
                      onPress: () async {
                        Navigator.of(dialogContext).pop();
                        await _openExistingChildFromConflict(medicalRecordId);
                      },
                      child: Flexible(
                        child: Text(
                          context.l10n.childFormOpenExistingChild(
                            medicalRecordId,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: Text(context.l10n.commonCancel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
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
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = (strings) =>
            strings.childFormOpenExistingFailed(medicalRecordId);
      });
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

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            context.floatingDockBottomPadding,
          ),
          child: ContentConstraint(
            maxWidth: 800,
            padding: EdgeInsets.zero,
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
                          onPress: _onBack,
                          builder: (_, _, child) => child!,
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 40,
                              minHeight: 40,
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              FLucideIcons.arrowLeft,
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
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 20,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  if (_errorMessage != null) ...[
                    AppAlertBanner(
                      key: const Key('register_child_error_banner'),
                      tone: AppAlertTone.danger,
                      message: _errorMessage!(context.l10n),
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
                            fontSize: 15,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 14),

                        FTextFormField(
                          key: const Key('child_full_name_field'),
                          control: FTextFieldControl.managed(
                            controller: _childNameController,
                          ),
                          label: Text(l10n.childFormFullNameLabel),
                          hint: l10n.childFormFullNameHint,
                          textInputAction: TextInputAction.next,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? l10n.childFormFullNameRequired
                              : null,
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
                              validator: (v) => ClinicalValidators.validateNik(
                                v,
                                l10n: l10n,
                                required: false,
                              ),
                            );
                            final dobField = AppDatePickerField(
                              key: const Key('child_dob_picker'),
                              label: l10n.childFormDobLabel,
                              value: _dateOfBirth,
                              onChanged: (picked) {
                                setState(() {
                                  _dateOfBirth = picked == null
                                      ? null
                                      : DateTime.utc(
                                          picked.year,
                                          picked.month,
                                          picked.day,
                                        );
                                });
                              },
                            );

                            if (twoCols) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: nikField),
                                  const SizedBox(width: 12),
                                  Expanded(child: dobField),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: pobField),
                                  const SizedBox(width: 12),
                                  Expanded(child: bloodField),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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

                        CascadingWilayahPicker(
                          scope: 'child_domicile',
                          keyPrefix: 'child_wilayah_picker_',
                          labelText: l10n.childFormDomicileLabel,
                          onChanged: (wilayah) {
                            _childWilayahId = wilayah?.id;
                          },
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
                            fontSize: 15,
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

                        FTextFormField(
                          key: const Key('guardian_full_name_field'),
                          control: FTextFieldControl.managed(
                            controller: _guardianNameController,
                          ),
                          label: Text(l10n.childFormGuardianFullNameLabel),
                          hint: l10n.childFormGuardianFullNameHint,
                          textInputAction: TextInputAction.next,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? l10n.childFormGuardianFullNameRequired
                              : null,
                        ),
                        const SizedBox(height: 14),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final twoCols = constraints.maxWidth >= 720;
                            final nikField = FTextFormField(
                              key: const Key('guardian_nik_field'),
                              control: FTextFieldControl.managed(
                                controller: _guardianNikController,
                              ),
                              label: Text(l10n.childFormGuardianNikLabel),
                              hint: l10n.childFormGuardianNikHint,
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              validator: (v) {
                                final text = v?.trim() ?? '';
                                if (text.isEmpty) {
                                  return l10n.childFormGuardianNikRequired;
                                }
                                return ClinicalValidators.validateNik(
                                  text,
                                  l10n: l10n,
                                );
                              },
                            );

                            final phoneField = FTextFormField(
                              key: const Key('guardian_phone_field'),
                              control: FTextFieldControl.managed(
                                controller: _guardianPhoneController,
                              ),
                              label: Text(l10n.childFormGuardianPhoneLabel),
                              hint: '0812-xxxx-xxxx',
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? l10n.childFormGuardianPhoneRequired
                                  : null,
                            );

                            if (twoCols) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: nikField),
                                  const SizedBox(width: 12),
                                  Expanded(child: phoneField),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                          CascadingWilayahPicker(
                            scope: 'guardian_domicile',
                            keyPrefix: 'guardian_wilayah_picker_',
                            labelText: l10n.childFormGuardianDomicileLabel,
                            onChanged: (wilayah) {
                              _guardianWilayahId = wilayah?.id;
                            },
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
                        : const Icon(FLucideIcons.check, size: 16),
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
    );
  }
}
