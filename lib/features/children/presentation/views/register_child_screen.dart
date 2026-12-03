import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/breakpoints.dart';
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

/// Screen for registering a new child with an accompanying guardian (`/children/new`).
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
  final _addressController = TextEditingController();
  final _disabilitiesController = TextEditingController();
  final _contraindicationsController = TextEditingController();

  DateTime? _dateOfBirth;
  ChildSex _sex = ChildSex.male;
  ChildBloodType? _bloodType;
  String? _childWilayahId;

  // Guardian Form Controllers
  ChildRelationshipType _guardianRelationship = ChildRelationshipType.mother;
  bool _isPrimaryGuardian = true;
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
    _addressController.dispose();
    _disabilitiesController.dispose();
    _contraindicationsController.dispose();

    _guardianNameController.dispose();
    _guardianNikController.dispose();
    _guardianPhoneController.dispose();
    _guardianAddressController.dispose();
    super.dispose();
  }

  Future<void> _submit({String? linkExistingGuardianId}) async {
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

      // Check child leaf wilayah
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

      // Check guardian leaf wilayah if different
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
          .registerChild(childRequest);

      if (!mounted) return;

      switch (result) {
        case ChildRegistrationSuccess(:final child):
          showFToast(
            context: context,
            title: Text('Child ${child.name} registered successfully.'),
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

  void _showGuardianConflictDialog(
    String guardianProfileId,
    String serverMessage,
  ) {
    showFDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext, style, animation) {
        return FDialog(
          key: const Key('guardian_conflict_dialog'),
          animation: animation,
          builder: (context, style) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Existing Guardian Found', style: style.titleTextStyle),
                const SizedBox(height: 8),
                Text(
                  'A guardian with this NIK already exists. Do you want to link this child to the existing guardian?',
                  style: style.bodyTextStyle,
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      key: const Key('guardian_conflict_cancel_button'),
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Cancel'),
                    ),
                    FButton(
                      key: const Key('guardian_conflict_confirm_button'),
                      onPress: () {
                        Navigator.of(dialogContext).pop();
                        _submit(linkExistingGuardianId: guardianProfileId);
                      },
                      child: const Text('Link to Existing Guardian'),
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
        return FDialog(
          key: const Key('duplicate_child_nik_dialog'),
          animation: animation,
          builder: (context, style) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Duplicate Child NIK', style: style.titleTextStyle),
                const SizedBox(height: 8),
                Text(
                  'A child with this NIK already exists (Medical Record ID: $medicalRecordId).',
                  style: style.bodyTextStyle,
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: const Text('Close'),
                    ),
                    FButton(
                      key: const Key('open_existing_child_button'),
                      onPress: () async {
                        Navigator.of(dialogContext).pop();
                        await _openExistingChildFromConflict(medicalRecordId);
                      },
                      child: Flexible(
                        child: Text('Open Existing Child ($medicalRecordId)'),
                      ),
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
    final colors = context.theme.colors;
    final tokens = context.visualTokens;

    return FScaffold(
      header: FHeader.nested(
        title: const Text('Register Child'),
        prefixes: [
          FHeaderAction.back(
            onPress: () {
              if (context.canPop()) context.pop();
            },
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: ContentConstraint(
            maxWidth: 800,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null) ...[
                    AppAlertBanner(
                      key: const Key('register_child_error_banner'),
                      tone: AppAlertTone.danger,
                      message: _errorMessage!,
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 1. Child Demographics Card
                  AppSurfaceCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Child Demographics',
                          style: typography.display.xs.copyWith(
                            color: tokens.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),

                        FTextFormField(
                          key: const Key('child_full_name_field'),
                          control: FTextFieldControl.managed(
                            controller: _childNameController,
                          ),
                          label: const Text('Child Full Name *'),
                          hint: 'Enter full name',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.user,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Child full name is required'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // NIK & DOB
                        FTextFormField(
                          key: const Key('child_nik_field'),
                          control: FTextFieldControl.managed(
                            controller: _childNikController,
                          ),
                          label: const Text('Child NIK (Optional)'),
                          hint: '16-digit NIK',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.idCard,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          validator: (v) {
                            final text = v?.trim() ?? '';
                            if (text.isNotEmpty &&
                                !RegExp(r'^\d{16}$').hasMatch(text)) {
                              return 'NIK must be exactly 16 digits';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        AppDatePickerField(
                          key: const Key('child_dob_picker'),
                          label: 'Date of Birth *',
                          value: _dateOfBirth,
                          onChanged: (picked) {
                            setState(() {
                              // Normalize to strict UTC midnight to avoid timezone day-shifts.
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
                        const SizedBox(height: 16),

                        // Sex Selection
                        Text(
                          'Sex *',
                          style: typography.body.sm.copyWith(
                            color: colors.foreground,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppSegmentedControl<ChildSex>(
                          options: const [
                            AppSegmentOption(
                              value: ChildSex.male,
                              label: 'Boy (Laki-laki)',
                            ),
                            AppSegmentOption(
                              value: ChildSex.female,
                              label: 'Girl (Perempuan)',
                            ),
                          ],
                          selected: _sex,
                          onChanged: (val) => setState(() => _sex = val),
                        ),
                        const SizedBox(height: 16),

                        // Place of Birth & Blood Type
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide =
                                constraints.maxWidth >= Breakpoints.medium;
                            final pobField = FTextFormField(
                              key: const Key('child_pob_field'),
                              control: FTextFieldControl.managed(
                                controller: _placeOfBirthController,
                              ),
                              label: const Text('Place of Birth'),
                              hint: 'City / Regency',
                              prefixBuilder: (context, style, states) =>
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: 12,
                                    ),
                                    child: Icon(
                                      FLucideIcons.mapPin,
                                      size: 18,
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                              textInputAction: TextInputAction.next,
                            );

                            final bloodField = FSelect<ChildBloodType>(
                              key: const Key('child_blood_type_dropdown'),
                              label: const Text('Blood Type'),
                              hint: 'Select blood type',
                              control: FSelectControl.lifted(
                                value: _bloodType,
                                onChange: (val) =>
                                    setState(() => _bloodType = val),
                              ),
                              items: const {
                                'A': ChildBloodType.a,
                                'B': ChildBloodType.b,
                                'AB': ChildBloodType.ab,
                                'O': ChildBloodType.o,
                              },
                            );

                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: pobField),
                                  const SizedBox(width: 16),
                                  Expanded(child: bloodField),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                pobField,
                                const SizedBox(height: 16),
                                bloodField,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Child Domicile Wilayah
                        CascadingWilayahPicker(
                          scope: 'child_domicile',
                          keyPrefix: 'child_wilayah_picker_',
                          labelText: 'Child Domicile (Wilayah) *',
                          onChanged: (wilayah) {
                            _childWilayahId = wilayah?.id;
                          },
                        ),
                        const SizedBox(height: 16),

                        FTextFormField(
                          key: const Key('child_disabilities_field'),
                          control: FTextFieldControl.managed(
                            controller: _disabilitiesController,
                          ),
                          label: const Text('Disabilities (Optional)'),
                          hint: 'Specify if any',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.accessibility,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: 16),

                        FTextFormField(
                          key: const Key('child_contraindications_field'),
                          control: FTextFieldControl.managed(
                            controller: _contraindicationsController,
                          ),
                          label: const Text(
                            'Contraindication Notes (Optional)',
                          ),
                          hint: 'Allergies or medical contraindications',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.triangleAlert,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 16),

                        FTextFormField(
                          key: const Key('child_address_field'),
                          control: FTextFieldControl.managed(
                            controller: _addressController,
                          ),
                          label: const Text('Street Address (Optional)'),
                          hint: 'Street, RT/RW, house number',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.house,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Guardian Details Card
                  AppSurfaceCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Guardian Details',
                          style: typography.display.xs.copyWith(
                            color: tokens.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide =
                                constraints.maxWidth >= Breakpoints.medium;
                            final relField = FSelect<ChildRelationshipType>(
                              key: const Key('guardian_relationship_dropdown'),
                              label: const Text('Relationship to Child *'),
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
                                'Grandmother':
                                    ChildRelationshipType.grandmother,
                                'Grandfather':
                                    ChildRelationshipType.grandfather,
                              },
                            );

                            final primarySwitch = FSwitch(
                              key: const Key('guardian_is_primary_switch'),
                              label: const Text('Primary Guardian'),
                              value: _isPrimaryGuardian,
                              onChange: (val) =>
                                  setState(() => _isPrimaryGuardian = val),
                            );

                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(flex: 3, child: relField),
                                  const SizedBox(width: 16),
                                  Expanded(flex: 2, child: primarySwitch),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                relField,
                                const SizedBox(height: 12),
                                primarySwitch,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        FTextFormField(
                          key: const Key('guardian_full_name_field'),
                          control: FTextFieldControl.managed(
                            controller: _guardianNameController,
                          ),
                          label: const Text('Guardian Full Name *'),
                          hint: 'Enter guardian name',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.user,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          textInputAction: TextInputAction.next,
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Guardian full name is required'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final wide =
                                constraints.maxWidth >= Breakpoints.medium;
                            final nikField = FTextFormField(
                              key: const Key('guardian_nik_field'),
                              control: FTextFieldControl.managed(
                                controller: _guardianNikController,
                              ),
                              label: const Text('Guardian NIK *'),
                              hint: '16-digit NIK',
                              prefixBuilder: (context, style, states) =>
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: 12,
                                    ),
                                    child: Icon(
                                      FLucideIcons.idCard,
                                      size: 18,
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                              keyboardType: TextInputType.number,
                              textInputAction: TextInputAction.next,
                              validator: (v) {
                                final text = v?.trim() ?? '';
                                if (text.isEmpty) {
                                  return 'Guardian NIK is required';
                                }
                                if (!RegExp(r'^\d{16}$').hasMatch(text)) {
                                  return 'NIK must be exactly 16 digits';
                                }
                                return null;
                              },
                            );

                            final phoneField = FTextFormField(
                              key: const Key('guardian_phone_field'),
                              control: FTextFieldControl.managed(
                                controller: _guardianPhoneController,
                              ),
                              label: const Text('Guardian Phone *'),
                              hint: '+628xxxxxxxxxx',
                              prefixBuilder: (context, style, states) =>
                                  Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      start: 12,
                                    ),
                                    child: Icon(
                                      FLucideIcons.phone,
                                      size: 18,
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.next,
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Guardian phone is required'
                                  : null,
                            );

                            if (wide) {
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(child: nikField),
                                  const SizedBox(width: 16),
                                  Expanded(child: phoneField),
                                ],
                              );
                            }
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                nikField,
                                const SizedBox(height: 16),
                                phoneField,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        FTextFormField(
                          key: const Key('guardian_address_field'),
                          control: FTextFieldControl.managed(
                            controller: _guardianAddressController,
                          ),
                          label: const Text('Guardian Address (Optional)'),
                          hint: 'Street, RT/RW, house number',
                          prefixBuilder: (context, style, states) => Padding(
                            padding: const EdgeInsetsDirectional.only(
                              start: 12,
                            ),
                            child: Icon(
                              FLucideIcons.house,
                              size: 18,
                              color: colors.mutedForeground,
                            ),
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 16),

                        FCheckbox(
                          key: const Key('same_wilayah_checkbox'),
                          label: const Text('Same Wilayah as Child'),
                          value: _sameWilayahAsChild,
                          onChange: (val) =>
                              setState(() => _sameWilayahAsChild = val),
                        ),

                        if (!_sameWilayahAsChild) ...[
                          const SizedBox(height: 16),
                          CascadingWilayahPicker(
                            scope: 'guardian_domicile',
                            keyPrefix: 'guardian_wilayah_picker_',
                            labelText:
                                'Guardian Domicile (4 Levels, Required) *',
                            onChanged: (wilayah) {
                              _guardianWilayahId = wilayah?.id;
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  FButton(
                    key: const Key('register_child_submit_button'),
                    onPress: _isSubmitting ? null : () => _submit(),
                    prefix: _isSubmitting
                        ? const FCircularProgress()
                        : const Icon(FLucideIcons.check),
                    child: Text(
                      _isSubmitting ? 'Registering...' : 'Register Child',
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
