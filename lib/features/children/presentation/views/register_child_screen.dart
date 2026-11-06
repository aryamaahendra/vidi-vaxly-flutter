import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_guardian_input.dart';
import '../../../../shared/models/child_registration_result.dart';
import '../../../../shared/models/create_child_request.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/models/wilayah.dart';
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

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? now,
      firstDate: DateTime(now.year - 18),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _dateOfBirth = picked;
      });
    }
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
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Child ${child.name} registered successfully.'),
            ),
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
        _errorMessage = e.toString();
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
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('guardian_conflict_dialog'),
          title: const Text('Existing Guardian Found'),
          content: Text(
            'A guardian with this NIK already exists. Do you want to link this child to the existing guardian?',
          ),
          actions: [
            TextButton(
              key: const Key('guardian_conflict_cancel_button'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const Key('guardian_conflict_confirm_button'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                _submit(linkExistingGuardianId: guardianProfileId);
              },
              child: const Text('Link to Existing Guardian'),
            ),
          ],
        );
      },
    );
  }

  void _showDuplicateChildNikDialog(
    String medicalRecordId,
    String serverMessage,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('duplicate_child_nik_dialog'),
          title: const Text('Duplicate Child NIK'),
          content: Text(
            'A child with this NIK already exists (Medical Record ID: $medicalRecordId).',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
            FilledButton(
              key: const Key('open_existing_child_button'),
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _openExistingChildFromConflict(medicalRecordId);
              },
              child: Text('Open Existing Child ($medicalRecordId)'),
            ),
          ],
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Register Child')),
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
                  if (_errorMessage != null) ...[
                    Container(
                      key: const Key('register_child_error_banner'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 1. Child Demographics Card
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Child Demographics',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Full Name
                          TextFormField(
                            key: const Key('child_full_name_field'),
                            controller: _childNameController,
                            decoration: const InputDecoration(
                              labelText: 'Child Full Name *',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Child full name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // NIK & Date of Birth Row
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth > 500;
                              final nikField = TextFormField(
                                key: const Key('child_nik_field'),
                                controller: _childNikController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'NIK (16 Digits)',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                  border: OutlineInputBorder(),
                                  helperText:
                                      'Optional national identity number',
                                ),
                                validator: (val) {
                                  if (val != null &&
                                      val.trim().isNotEmpty &&
                                      val.trim().length != 16) {
                                    return 'NIK must be exactly 16 digits';
                                  }
                                  return null;
                                },
                              );

                              final dobField = InkWell(
                                key: const Key('child_dob_picker'),
                                onTap: _pickDateOfBirth,
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'Date of Birth *',
                                    prefixIcon: Icon(
                                      Icons.calendar_today_outlined,
                                    ),
                                    border: OutlineInputBorder(),
                                  ),
                                  child: Text(
                                    _dateOfBirth != null
                                        ? '${_dateOfBirth!.year}-${_dateOfBirth!.month.toString().padLeft(2, '0')}-${_dateOfBirth!.day.toString().padLeft(2, '0')}'
                                        : 'Select date of birth',
                                    style: _dateOfBirth != null
                                        ? theme.textTheme.bodyMedium
                                        : theme.textTheme.bodyMedium?.copyWith(
                                            color: theme.hintColor,
                                          ),
                                  ),
                                ),
                              );

                              if (wide) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: nikField),
                                    const SizedBox(width: 16),
                                    Expanded(child: dobField),
                                  ],
                                );
                              }
                              return Column(
                                children: [
                                  nikField,
                                  const SizedBox(height: 16),
                                  dobField,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // Sex Segmented Selection
                          Text('Sex *', style: theme.textTheme.labelMedium),
                          const SizedBox(height: 6),
                          SegmentedButton<ChildSex>(
                            key: const Key('child_sex_segmented'),
                            segments: const [
                              ButtonSegment(
                                value: ChildSex.male,
                                label: Text('Male'),
                                icon: Icon(Icons.male),
                              ),
                              ButtonSegment(
                                value: ChildSex.female,
                                label: Text('Female'),
                                icon: Icon(Icons.female),
                              ),
                            ],
                            selected: {_sex},
                            onSelectionChanged: (selected) {
                              setState(() {
                                _sex = selected.first;
                              });
                            },
                          ),
                          const SizedBox(height: 16),

                          // Place of Birth & Blood Type Row
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth > 500;
                              final pobField = TextFormField(
                                key: const Key('child_pob_field'),
                                controller: _placeOfBirthController,
                                decoration: const InputDecoration(
                                  labelText: 'Place of Birth',
                                  prefixIcon: Icon(
                                    Icons.location_city_outlined,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                              );

                              final bloodTypeField =
                                  DropdownButtonFormField<ChildBloodType?>(
                                    key: const Key('child_blood_type_dropdown'),
                                    initialValue: _bloodType,
                                    decoration: const InputDecoration(
                                      labelText: 'Blood Type',
                                      prefixIcon: Icon(
                                        Icons.bloodtype_outlined,
                                      ),
                                      border: OutlineInputBorder(),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: null,
                                        child: Text('Unknown'),
                                      ),
                                      DropdownMenuItem(
                                        value: ChildBloodType.a,
                                        child: Text('A'),
                                      ),
                                      DropdownMenuItem(
                                        value: ChildBloodType.b,
                                        child: Text('B'),
                                      ),
                                      DropdownMenuItem(
                                        value: ChildBloodType.ab,
                                        child: Text('AB'),
                                      ),
                                      DropdownMenuItem(
                                        value: ChildBloodType.o,
                                        child: Text('O'),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      setState(() {
                                        _bloodType = val;
                                      });
                                    },
                                  );

                              if (wide) {
                                return Row(
                                  children: [
                                    Expanded(child: pobField),
                                    const SizedBox(width: 16),
                                    Expanded(child: bloodTypeField),
                                  ],
                                );
                              }
                              return Column(
                                children: [
                                  pobField,
                                  const SizedBox(height: 16),
                                  bloodTypeField,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // Disabilities & Contraindications
                          TextFormField(
                            key: const Key('child_disabilities_field'),
                            controller: _disabilitiesController,
                            decoration: const InputDecoration(
                              labelText: 'Disabilities (Optional)',
                              prefixIcon: Icon(Icons.accessible_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const Key('child_contraindications_field'),
                            controller: _contraindicationsController,
                            decoration: const InputDecoration(
                              labelText:
                                  'Contraindications / Allergies (Optional)',
                              prefixIcon: Icon(Icons.warning_amber_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Address
                          TextFormField(
                            key: const Key('child_address_field'),
                            controller: _addressController,
                            decoration: const InputDecoration(
                              labelText: 'Street Address (Optional)',
                              prefixIcon: Icon(Icons.home_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Child Wilayah Picker
                          CascadingWilayahPicker(
                            scope: 'child_domicile',
                            keyPrefix: 'child_wilayah_picker_',
                            labelText: 'Child Domicile (4 Levels, Required) *',
                            onChanged: (leafWilayah) {
                              setState(() {
                                _childWilayahId = leafWilayah?.id;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 2. Guardian Details Card
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(color: theme.colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Guardian Details',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Relationship & Primary Status
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth > 500;
                              final relField =
                                  DropdownButtonFormField<
                                    ChildRelationshipType
                                  >(
                                    key: const Key(
                                      'guardian_relationship_dropdown',
                                    ),
                                    initialValue: _guardianRelationship,
                                    decoration: const InputDecoration(
                                      labelText: 'Relationship to Child *',
                                      prefixIcon: Icon(
                                        Icons.family_restroom_outlined,
                                      ),
                                      border: OutlineInputBorder(),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                        value: ChildRelationshipType.mother,
                                        child: Text('Mother'),
                                      ),
                                      DropdownMenuItem(
                                        value: ChildRelationshipType.father,
                                        child: Text('Father'),
                                      ),
                                      DropdownMenuItem(
                                        value: ChildRelationshipType.guardian,
                                        child: Text('Guardian'),
                                      ),
                                      DropdownMenuItem(
                                        value:
                                            ChildRelationshipType.grandmother,
                                        child: Text('Grandmother'),
                                      ),
                                      DropdownMenuItem(
                                        value:
                                            ChildRelationshipType.grandfather,
                                        child: Text('Grandfather'),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() {
                                          _guardianRelationship = val;
                                        });
                                      }
                                    },
                                  );

                              final primarySwitch = SwitchListTile(
                                key: const Key('guardian_is_primary_switch'),
                                title: const Text('Primary Guardian'),
                                value: _isPrimaryGuardian,
                                onChanged: (val) {
                                  setState(() {
                                    _isPrimaryGuardian = val;
                                  });
                                },
                              );

                              if (wide) {
                                return Row(
                                  children: [
                                    Expanded(child: relField),
                                    const SizedBox(width: 16),
                                    Expanded(child: primarySwitch),
                                  ],
                                );
                              }
                              return Column(
                                children: [relField, primarySwitch],
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // Guardian Full Name
                          TextFormField(
                            key: const Key('guardian_full_name_field'),
                            controller: _guardianNameController,
                            decoration: const InputDecoration(
                              labelText: 'Guardian Full Name *',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Guardian name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Guardian NIK & Phone
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth > 500;
                              final nikField = TextFormField(
                                key: const Key('guardian_nik_field'),
                                controller: _guardianNikController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Guardian NIK (16 Digits) *',
                                  prefixIcon: Icon(Icons.badge_outlined),
                                  border: OutlineInputBorder(),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Guardian NIK is required';
                                  }
                                  if (val.trim().length != 16) {
                                    return 'Guardian NIK must be exactly 16 digits';
                                  }
                                  return null;
                                },
                              );

                              final phoneField = TextFormField(
                                key: const Key('guardian_phone_field'),
                                controller: _guardianPhoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  labelText: 'Phone Number *',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                  border: OutlineInputBorder(),
                                ),
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Guardian phone number is required';
                                  }
                                  return null;
                                },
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
                                children: [
                                  nikField,
                                  const SizedBox(height: 16),
                                  phoneField,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 16),

                          // Guardian Address
                          TextFormField(
                            key: const Key('guardian_address_field'),
                            controller: _guardianAddressController,
                            decoration: const InputDecoration(
                              labelText: 'Guardian Street Address (Optional)',
                              prefixIcon: Icon(Icons.home_outlined),
                              border: OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Same Wilayah Checkbox
                          CheckboxListTile(
                            key: const Key('same_wilayah_checkbox'),
                            title: const Text('Same Wilayah as Child'),
                            subtitle: const Text(
                              'Uncheck to specify a different administrative domicile for the guardian.',
                            ),
                            value: _sameWilayahAsChild,
                            onChanged: (val) {
                              setState(() {
                                _sameWilayahAsChild = val ?? true;
                              });
                            },
                          ),

                          // Separate Guardian Wilayah Picker
                          if (!_sameWilayahAsChild) ...[
                            const SizedBox(height: 12),
                            CascadingWilayahPicker(
                              scope: 'guardian_domicile',
                              keyPrefix: 'guardian_wilayah_picker_',
                              labelText:
                                  'Guardian Domicile (4 Levels, Required) *',
                              onChanged: (leafWilayah) {
                                setState(() {
                                  _guardianWilayahId = leafWilayah?.id;
                                });
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  FilledButton.icon(
                    key: const Key('register_child_submit_button'),
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_circle_outline),
                    label: Text(
                      _isSubmitting ? 'Registering...' : 'Register Child',
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isSubmitting ? null : () => _submit(),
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
