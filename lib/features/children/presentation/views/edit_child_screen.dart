import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/update_child_request.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/models/wilayah.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/children_providers.dart';

/// Screen for updating child demographic info and transferring administrative domicile (`/children/:id/edit`).
class EditChildScreen extends ConsumerStatefulWidget {
  const EditChildScreen({super.key, required this.childId});

  final String childId;

  @override
  ConsumerState<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends ConsumerState<EditChildScreen> {
  final _formKey = GlobalKey<FormState>();

  final _childNameController = TextEditingController();
  final _childNikController = TextEditingController();
  final _placeOfBirthController = TextEditingController();
  final _disabilitiesController = TextEditingController();
  final _contraindicationsController = TextEditingController();

  DateTime? _dateOfBirth;
  ChildSex _sex = ChildSex.male;
  ChildBloodType? _bloodType;
  String? _childWilayahId;

  bool _isInitialized = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _childNameController.dispose();
    _childNikController.dispose();
    _placeOfBirthController.dispose();
    _disabilitiesController.dispose();
    _contraindicationsController.dispose();
    super.dispose();
  }

  void _initializeWithChild(ChildDetail child) {
    if (_isInitialized) return;
    _isInitialized = true;

    _childNameController.text = child.name;
    _childNikController.text = child.nik ?? '';
    _placeOfBirthController.text = child.placeOfBirth ?? '';
    _disabilitiesController.text = child.disability ?? '';
    _contraindicationsController.text = child.contraindicationNotes ?? '';
    _dateOfBirth = child.dateOfBirth;
    _sex = child.sex;
    _bloodType = child.bloodType;
    _childWilayahId = child.wilayah.id;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final childWilayah = child.wilayah;
      final targetLevel =
          childWilayah.level != null && childWilayah.level!.isNotEmpty
          ? WilayahLevel.fromString(childWilayah.level!)
          : WilayahLevel.desaKelurahan;

      ref
          .read(wilayahCascadeFamily('edit_child_domicile').notifier)
          .prefillFromWilayahId(
            childWilayah.id,
            searchCode: childWilayah.code?.trim().isNotEmpty == true
                ? childWilayah.code!.trim()
                : null,
            searchName: childWilayah.name.trim().isNotEmpty
                ? childWilayah.name.trim()
                : null,
            level: targetLevel,
          );
    });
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

  Future<void> _submit() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_dateOfBirth == null) {
      setState(() {
        _errorMessage = 'Date of birth is required.';
      });
      return;
    }

    final wilayahState = ref.read(wilayahCascadeFamily('edit_child_domicile'));
    final selectedLeafId = wilayahState.leafWilayahId ?? _childWilayahId;

    if (selectedLeafId == null || selectedLeafId.isEmpty) {
      setState(() {
        _errorMessage = 'Leaf village/ward (Desa/Kelurahan) is required.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final request = UpdateChildRequest(
        name: _childNameController.text.trim(),
        nik: _childNikController.text.trim().isNotEmpty
            ? _childNikController.text.trim()
            : null,
        placeOfBirth: _placeOfBirthController.text.trim().isNotEmpty
            ? _placeOfBirthController.text.trim()
            : null,
        dateOfBirth: _dateOfBirth,
        sex: _sex,
        bloodType: _bloodType,
        disability: _disabilitiesController.text.trim().isNotEmpty
            ? _disabilitiesController.text.trim()
            : null,
        contraindicationNotes:
            _contraindicationsController.text.trim().isNotEmpty
            ? _contraindicationsController.text.trim()
            : null,
        wilayahId: selectedLeafId,
      );

      final updated = await ref
          .read(childActionsControllerProvider)
          .updateChild(widget.childId, request);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Child ${updated.name} updated successfully.')),
      );

      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/children/${widget.childId}');
      }
    } catch (e) {
      if (!mounted) return;
      if (e is AppException && e.code == AppErrorCode.conflict) {
        final medicalRecordId = e.conflictingMedicalRecordId;
        if (medicalRecordId != null && medicalRecordId.isNotEmpty) {
          _showDuplicateChildNikDialog(medicalRecordId, e.message);
          return;
        }
      }
      setState(() {
        _errorMessage = e is AppException ? e.message : e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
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
    final detailAsync = ref.watch(childDetailProvider(widget.childId));

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Child Details')),
      body: SafeArea(
        child: detailAsync.when(
          loading: () => const Center(
            key: Key('edit_child_loading'),
            child: CircularProgressIndicator(),
          ),
          error: (error, _) => Center(
            key: const Key('edit_child_error'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 48,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to load child record',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    error.toString(),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    key: const Key('edit_child_retry_button'),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                    onPressed: () =>
                        ref.invalidate(childDetailProvider(widget.childId)),
                  ),
                ],
              ),
            ),
          ),
          data: (child) {
            _initializeWithChild(child);

            return SingleChildScrollView(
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
                          key: const Key('edit_child_error_banner'),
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

                      // Medical Record ID Banner
                      Card(
                        elevation: 0,
                        color: theme.colorScheme.surfaceContainerHighest,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.badge_outlined),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Medical Record ID',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    child.medicalRecordId,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Demographics Card
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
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
                                key: const Key('edit_child_full_name_field'),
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

                              // NIK & DOB Row
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = constraints.maxWidth > 500;
                                  final nikField = TextFormField(
                                    key: const Key('edit_child_nik_field'),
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
                                    key: const Key('edit_child_dob_picker'),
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
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ),
                                  );

                                  if (wide) {
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                key: const Key('edit_child_sex_segmented'),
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
                                    key: const Key('edit_child_pob_field'),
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
                                        key: const Key(
                                          'edit_child_blood_type_dropdown',
                                        ),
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
                                key: const Key('edit_child_disabilities_field'),
                                controller: _disabilitiesController,
                                decoration: const InputDecoration(
                                  labelText: 'Disabilities (Optional)',
                                  prefixIcon: Icon(Icons.accessible_outlined),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                key: const Key(
                                  'edit_child_contraindications_field',
                                ),
                                controller: _contraindicationsController,
                                decoration: const InputDecoration(
                                  labelText: 'Contraindications / Allergies (Optional)',
                                  prefixIcon: Icon(
                                    Icons.warning_amber_outlined,
                                  ),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Domicile Transfer ("Pindah Wilayah") Card
                      Card(
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.swap_horiz_rounded,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Administrative Domicile (Pindah Wilayah)',
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: theme.colorScheme.primary,
                                        ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color:
                                      theme.colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 20,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Updating Wilayah transfers the child\'s administrative domicile (Pindah Wilayah) across health jurisdictions.',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),

                              // 4-level Wilayah Picker prefilled with child's current wilayah
                              CascadingWilayahPicker(
                                scope: 'edit_child_domicile',
                                keyPrefix: 'edit_child_wilayah_picker_',
                                labelText: 'Administrative Domicile (4 Levels, Required) *',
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

                      // Save Button
                      FilledButton.icon(
                        key: const Key('edit_child_save_button'),
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _isSubmitting ? 'Saving...' : 'Save Changes',
                        ),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isSubmitting ? null : _submit,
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
