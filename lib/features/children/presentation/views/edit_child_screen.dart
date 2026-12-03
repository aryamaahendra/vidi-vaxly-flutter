import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/update_child_request.dart';
import '../../../../shared/models/wilayah.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_segmented_control.dart';
import '../../../../shared/widgets/app_surface_card.dart';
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
      if (!mounted) return;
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

      showFToast(
        context: context,
        title: Text('Child ${updated.name} updated successfully.'),
        icon: const Icon(FLucideIcons.check),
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
          _showDuplicateChildNikDialog(medicalRecordId);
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

  void _showDuplicateChildNikDialog(String medicalRecordId) {
    showFDialog<void>(
      context: context,
      builder: (dialogContext, style, animation) => _DuplicateNikDialog(
        animation: animation,
        medicalRecordId: medicalRecordId,
        onClose: () => Navigator.of(dialogContext).pop(),
        onOpenExisting: () async {
          Navigator.of(dialogContext).pop();
          await _openExistingChildFromConflict(medicalRecordId);
        },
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
    final detailAsync = ref.watch(childDetailProvider(widget.childId));

    return FScaffold(
      header: FHeader.nested(
        title: const Text('Edit Child Details'),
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
        child: detailAsync.when(
          loading: () => const Center(child: FCircularProgress()),
          error: (error, _) => Center(
            key: const Key('edit_child_error'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    FLucideIcons.alertCircle,
                    size: 48,
                    color: tokens.crimson,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Failed to load child record',
                    style: typography.display.xs,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error is AppException ? error.message : error.toString(),
                    textAlign: TextAlign.center,
                    style: typography.body.sm.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FButton(
                    key: const Key('edit_child_retry_button'),
                    onPress: () =>
                        ref.invalidate(childDetailProvider(widget.childId)),
                    prefix: const Icon(FLucideIcons.refreshCw),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
          data: (child) {
            _initializeWithChild(child);

            return SingleChildScrollView(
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
                          key: const Key('edit_child_error_banner'),
                          tone: AppAlertTone.danger,
                          message: _errorMessage!,
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Identity Summary Card (Read-only MRN)
                      AppSurfaceCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              FLucideIcons.idCard,
                              color: tokens.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Medical Record ID',
                                    style: typography.body.xs.copyWith(
                                      color: colors.mutedForeground,
                                    ),
                                  ),
                                  Text(
                                    child.medicalRecordId,
                                    style: typography.body.md.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      _DemographicsSection(
                        nameController: _childNameController,
                        nikController: _childNikController,
                        pobController: _placeOfBirthController,
                        disabilitiesController: _disabilitiesController,
                        contraindicationsController:
                            _contraindicationsController,
                        dateOfBirth: _dateOfBirth,
                        sex: _sex,
                        bloodType: _bloodType,
                        onDateOfBirthChanged: (picked) {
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
                        onSexChanged: (val) => setState(() => _sex = val),
                        onBloodTypeChanged: (val) =>
                            setState(() => _bloodType = val),
                      ),
                      const SizedBox(height: 24),

                      _DomicileTransferSection(
                        onWilayahChanged: (leafWilayah) {
                          setState(() {
                            _childWilayahId = leafWilayah?.id;
                          });
                        },
                      ),
                      const SizedBox(height: 24),

                      // Save Button
                      FButton(
                        key: const Key('edit_child_save_button'),
                        onPress: _isSubmitting ? null : _submit,
                        prefix: _isSubmitting
                            ? const FCircularProgress()
                            : const Icon(FLucideIcons.save),
                        child: Text(
                          _isSubmitting ? 'Saving...' : 'Save Changes',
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

class _FieldPrefixIcon extends StatelessWidget {
  const _FieldPrefixIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12),
      child: Icon(icon, size: 18, color: context.theme.colors.mutedForeground),
    );
  }
}

class _DemographicsSection extends StatelessWidget {
  const _DemographicsSection({
    required this.nameController,
    required this.nikController,
    required this.pobController,
    required this.disabilitiesController,
    required this.contraindicationsController,
    required this.dateOfBirth,
    required this.sex,
    required this.bloodType,
    required this.onDateOfBirthChanged,
    required this.onSexChanged,
    required this.onBloodTypeChanged,
  });

  final TextEditingController nameController;
  final TextEditingController nikController;
  final TextEditingController pobController;
  final TextEditingController disabilitiesController;
  final TextEditingController contraindicationsController;
  final DateTime? dateOfBirth;
  final ChildSex sex;
  final ChildBloodType? bloodType;
  final ValueChanged<DateTime?> onDateOfBirthChanged;
  final ValueChanged<ChildSex> onSexChanged;
  final ValueChanged<ChildBloodType?> onBloodTypeChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Demographic Information',
            style: typography.display.xs.copyWith(
              color: tokens.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),

          FTextFormField(
            key: const Key('edit_child_full_name_field'),
            control: FTextFieldControl.managed(controller: nameController),
            label: const Text('Child Full Name *'),
            prefixBuilder: (context, style, states) =>
                const _FieldPrefixIcon(FLucideIcons.user),
            textInputAction: TextInputAction.next,
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Child full name is required'
                : null,
          ),
          const SizedBox(height: 16),

          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= Breakpoints.medium;
              final nikField = FTextFormField(
                key: const Key('edit_child_nik_field'),
                control: FTextFieldControl.managed(controller: nikController),
                label: const Text('Child NIK (Optional)'),
                hint: '16-digit NIK',
                prefixBuilder: (context, style, states) =>
                    const _FieldPrefixIcon(FLucideIcons.idCard),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                validator: (v) {
                  final text = v?.trim() ?? '';
                  if (text.isNotEmpty && !RegExp(r'^\d{16}$').hasMatch(text)) {
                    return 'NIK must be exactly 16 digits';
                  }
                  return null;
                },
              );

              final dobField = AppDatePickerField(
                key: const Key('edit_child_dob_picker'),
                label: 'Date of Birth *',
                value: dateOfBirth,
                onChanged: onDateOfBirthChanged,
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [nikField, const SizedBox(height: 16), dobField],
              );
            },
          ),
          const SizedBox(height: 16),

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
              AppSegmentOption(value: ChildSex.male, label: 'Boy (Laki-laki)'),
              AppSegmentOption(
                value: ChildSex.female,
                label: 'Girl (Perempuan)',
              ),
            ],
            selected: sex,
            onChanged: onSexChanged,
          ),
          const SizedBox(height: 16),

          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= Breakpoints.medium;
              final pobField = FTextFormField(
                key: const Key('edit_child_pob_field'),
                control: FTextFieldControl.managed(controller: pobController),
                label: const Text('Place of Birth'),
                prefixBuilder: (context, style, states) =>
                    const _FieldPrefixIcon(FLucideIcons.mapPin),
                textInputAction: TextInputAction.next,
              );

              final bloodField = FSelect<ChildBloodType>(
                key: const Key('edit_child_blood_dropdown'),
                label: const Text('Blood Type'),
                hint: 'Select blood type',
                control: FSelectControl.lifted(
                  value: bloodType,
                  onChange: onBloodTypeChanged,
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
                children: [pobField, const SizedBox(height: 16), bloodField],
              );
            },
          ),
          const SizedBox(height: 16),

          FTextFormField(
            key: const Key('edit_child_disabilities_field'),
            control: FTextFieldControl.managed(
              controller: disabilitiesController,
            ),
            label: const Text('Disabilities (Optional)'),
            prefixBuilder: (context, style, states) =>
                const _FieldPrefixIcon(FLucideIcons.accessibility),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 16),

          FTextFormField(
            key: const Key('edit_child_contraindications_field'),
            control: FTextFieldControl.managed(
              controller: contraindicationsController,
            ),
            label: const Text('Contraindication Notes (Optional)'),
            prefixBuilder: (context, style, states) =>
                const _FieldPrefixIcon(FLucideIcons.triangleAlert),
            maxLines: 2,
          ),
        ],
      ),
    );
  }
}

class _DomicileTransferSection extends StatelessWidget {
  const _DomicileTransferSection({required this.onWilayahChanged});

  final ValueChanged<Wilayah?> onWilayahChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                FLucideIcons.arrowLeftRight,
                color: tokens.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Administrative Domicile (Pindah Wilayah)',
                  style: typography.display.xs.copyWith(
                    color: tokens.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: tokens.paperAlt,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Icon(FLucideIcons.info, size: 20, color: tokens.inkMuted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Updating Wilayah transfers the child\'s administrative domicile (Pindah Wilayah) across health jurisdictions.',
                    style: typography.body.xs.copyWith(color: tokens.inkMuted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          CascadingWilayahPicker(
            scope: 'edit_child_domicile',
            keyPrefix: 'edit_child_wilayah_picker_',
            labelText: 'Administrative Domicile (4 Levels, Required) *',
            onChanged: onWilayahChanged,
          ),
        ],
      ),
    );
  }
}

class _DuplicateNikDialog extends StatelessWidget {
  const _DuplicateNikDialog({
    required this.animation,
    required this.medicalRecordId,
    required this.onClose,
    required this.onOpenExisting,
  });

  final Animation<double> animation;
  final String medicalRecordId;
  final VoidCallback onClose;
  final VoidCallback onOpenExisting;

  @override
  Widget build(BuildContext context) {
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
                  onPress: onClose,
                  child: const Text('Close'),
                ),
                FButton(
                  key: const Key('open_existing_child_button'),
                  onPress: onOpenExisting,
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
  }
}
