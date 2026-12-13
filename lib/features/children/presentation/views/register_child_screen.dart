import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_guardian_input.dart';
import '../../../../shared/models/child_registration_result.dart';
import '../../../../shared/models/create_child_request.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/models/wilayah.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_segmented_control.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../../../../shared/widgets/content_constraint.dart';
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
  String? _errorMessage;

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
          _errorMessage = 'Date of birth is required.';
        });
        return;
      }

      final childWilayahState = ref.read(
        wilayahCascadeFamily('child_domicile'),
      );
      if (!childWilayahState.isComplete ||
          childWilayahState.leafWilayahId == null) {
        setState(() {
          _errorMessage =
              'Child domicile village/ward (Desa/Kelurahan) is required.';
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
            _errorMessage =
                'Guardian domicile village/ward (Desa/Kelurahan) is required.';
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
          showFToast(
            context: context,
            title: Text('Registered ${child.name} (${child.medicalRecordId}).'),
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
      _showAmbiguousTimeoutDialog();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is AppException
            ? e.message
            : 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  void _showAmbiguousTimeoutDialog() {
    showFDialog<void>(
      context: context,
      builder: (dialogContext, style, animation) => FDialog(
        animation: animation,
        builder: (context, style) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Connection Timed Out',
                style: DefaultTextStyle.of(context).style
                    .copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'The server took too long to respond. Retry now or save to the Sync Outbox to avoid creating a duplicate.',
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FButton(
                    variant: FButtonVariant.outline,
                    onPress: () {
                      Navigator.of(dialogContext).pop();
                      _submit(forceOutbox: true);
                    },
                    child: const Text('Save to Sync Outbox'),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    onPress: () {
                      Navigator.of(dialogContext).pop();
                      _submit();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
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
                            'Existing Guardian Found',
                            style: style.titleTextStyle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'A guardian with this NIK already exists. Link this child to the existing guardian profile?',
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
                      child: const Text('Link to Existing Guardian'),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      key: const Key('guardian_conflict_cancel_button'),
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Cancel'),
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
                            'Duplicate Child NIK',
                            style: style.titleTextStyle,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'This NIK is already registered ($medicalRecordId).',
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
                          'Open Existing Child ($medicalRecordId)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Cancel'),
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
          _errorMessage =
              'The existing child record ($medicalRecordId) could not be opened. Please verify the record or try again.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'The existing child record ($medicalRecordId) could not be opened. Please check your connection and try again.';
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
                        label: 'Cancel and go back',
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
                          'Register Child',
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
                      message: _errorMessage!,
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
                          'Child Demographics',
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
                          label: const Text('Full Name *'),
                          hint: 'Child full name',
                          textInputAction: TextInputAction.next,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Child full name is required.'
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
                              label: const Text('NIK (16 digits)'),
                              hint: 'Optional',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              validator: (v) {
                                final text = v?.trim() ?? '';
                                if (text.isNotEmpty &&
                                    !RegExp(r'^\d{16}$').hasMatch(text)) {
                                  return 'NIK must be 16 digits';
                                }
                                return null;
                              },
                            );
                            final dobField = AppDatePickerField(
                              key: const Key('child_dob_picker'),
                              label: 'Date of Birth *',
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
                          'Sex *',
                          style: typography.body.xs.copyWith(
                            color: tokens.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        AppSegmentedControl<ChildSex>(
                          options: const [
                            AppSegmentOption(
                              value: ChildSex.male,
                              label: 'Male',
                            ),
                            AppSegmentOption(
                              value: ChildSex.female,
                              label: 'Female',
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
                              label: const Text('Place of Birth'),
                              hint: 'Optional',
                              textInputAction: TextInputAction.next,
                            );

                            final bloodField = FSelect<ChildBloodType?>(
                              key: const Key('child_blood_type_dropdown'),
                              label: const Text('Blood Type'),
                              hint: 'Unknown',
                              control: FSelectControl.lifted(
                                value: _bloodType,
                                onChange: (val) =>
                                    setState(() => _bloodType = val),
                              ),
                              items: const {
                                'Unknown': null,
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
                          label: const Text('Disability / Special Care Notes'),
                          hint: 'Optional special care or disability notes',
                          maxLines: 2,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 14),

                        FTextFormField(
                          key: const Key('child_contraindications_field'),
                          control: FTextFieldControl.managed(
                            controller: _contraindicationsController,
                          ),
                          label: const Text('Contraindication Notes'),
                          hint: 'Optional clinical contraindications',
                          maxLines: 2,
                        ),
                        const SizedBox(height: 14),
                        Container(height: 1, color: tokens.divider),
                        const SizedBox(height: 14),

                        CascadingWilayahPicker(
                          scope: 'child_domicile',
                          keyPrefix: 'child_wilayah_picker_',
                          labelText: 'Child Domicile Wilayah *',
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
                          'Primary Guardian',
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 15,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 14),

                        FSelect<ChildRelationshipType>(
                          key: const Key('guardian_relationship_dropdown'),
                          label: const Text('Relationship'),
                          control: FSelectControl.lifted(
                            value: _guardianRelationship,
                            onChange: (val) {
                              if (val != null) {
                                setState(() => _guardianRelationship = val);
                              }
                            },
                          ),
                          items: const {
                            'Mother': ChildRelationshipType.mother,
                            'Father': ChildRelationshipType.father,
                            'Guardian': ChildRelationshipType.guardian,
                            'Grandmother': ChildRelationshipType.grandmother,
                            'Grandfather': ChildRelationshipType.grandfather,
                          },
                        ),
                        const SizedBox(height: 14),

                        FTextFormField(
                          key: const Key('guardian_full_name_field'),
                          control: FTextFieldControl.managed(
                            controller: _guardianNameController,
                          ),
                          label: const Text('Guardian Full Name'),
                          hint: 'Guardian name',
                          textInputAction: TextInputAction.next,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Guardian full name is required.'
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
                              label: const Text('Guardian NIK'),
                              hint: '16 digits',
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              validator: (v) {
                                final text = v?.trim() ?? '';
                                if (text.isEmpty) {
                                  return 'Guardian NIK is required.';
                                }
                                if (!RegExp(r'^\d{16}$').hasMatch(text)) {
                                  return 'NIK must be 16 digits';
                                }
                                return null;
                              },
                            );

                            final phoneField = FTextFormField(
                              key: const Key('guardian_phone_field'),
                              control: FTextFieldControl.managed(
                                controller: _guardianPhoneController,
                              ),
                              label: const Text('Phone Number'),
                              hint: '0812-xxxx-xxxx',
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Phone number is required.'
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
                          label: const Text('Street Address'),
                          hint: 'Optional street address',
                          maxLines: 2,
                        ),
                        const SizedBox(height: 14),

                        FCheckbox(
                          key: const Key('same_wilayah_checkbox'),
                          label: const Text('Guardian Wilayah same as child'),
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
                            labelText: 'Guardian Domicile Wilayah',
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
                      _isSubmitting ? 'Registering...' : 'Register Child',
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
