import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/update_child_request.dart';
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

/// Screen for updating child demographic info and administrative domicile (`/children/:id/edit`),
/// matching ChildFormPage.tsx (mode: 'edit').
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
  ChildSex _sex = ChildSex.female;
  ChildBloodType? _bloodType;
  String? _childWilayahId;

  bool _isInitialized = false;
  bool _isSubmitting = false;
  // Resolve the message on rebuild because tabs retain state across locale changes.
  String Function(AppLocalizations)? _errorMessage;

  @override
  void dispose() {
    _childNameController.dispose();
    _childNikController.dispose();
    _placeOfBirthController.dispose();
    _disabilitiesController.dispose();
    _contraindicationsController.dispose();
    super.dispose();
  }

  void _onBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/children/${widget.childId}');
    }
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
        _errorMessage = (strings) => strings.childFormDobRequired;
      });
      return;
    }

    final wilayahState = ref.read(wilayahCascadeFamily('edit_child_domicile'));
    final selectedLeafId = wilayahState.leafWilayahId ?? _childWilayahId;

    if (selectedLeafId == null || selectedLeafId.isEmpty) {
      setState(() {
        _errorMessage = (strings) => strings.childFormDomicileRequired;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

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
      contraindicationNotes: _contraindicationsController.text.trim().isNotEmpty
          ? _contraindicationsController.text.trim()
          : null,
      wilayahId: selectedLeafId,
    );

    try {
      final updated = await ref
          .read(childActionsControllerProvider)
          .updateChild(widget.childId, request);

      if (!mounted) return;

      final isQueuedOffline =
          updated.isProvisional ||
          !ref.read(connectivityProvider).isEffectivelyOnline;
      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => isQueuedOffline
              ? l10n.editChildSavedOutbox(updated.name)
              : l10n.editChildUpdatedSuccess(updated.name),
        ),
        icon: const Icon(FLucideIcons.check),
      );

      _onBack();
    } on AmbiguousWriteTimeoutException {
      if (!mounted) return;
      _showAmbiguousTimeoutDialog(request);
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

  void _showAmbiguousTimeoutDialog(UpdateChildRequest request) {
    showAmbiguousWriteTimeoutDialog(
      context,
      onSaveToOutbox: () => _submitWithOutbox(request),
      onRetry: () => _submit(),
    );
  }

  Future<void> _submitWithOutbox(UpdateChildRequest request) async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final updated = await ref
          .read(childActionsControllerProvider)
          .updateChild(widget.childId, request, forceOutbox: true);
      if (!mounted) return;
      showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.editChildSavedOutbox(updated.name)),
        icon: const Icon(FLucideIcons.check),
      );
      _onBack();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = (strings) => localizeError(e, strings);
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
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
    final detailAsync = ref.watch(childDetailProvider(widget.childId));

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: detailAsync.when(
          loading: () => const Center(child: FCircularProgress()),
          error: (error, _) => SingleChildScrollView(
            key: const Key('edit_child_error'),
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              context.floatingDockBottomPadding,
            ),
            child: ContentConstraint(
              maxWidth: 800,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _FormHeaderRow(
                    title: l10n.childDetailNotFoundTitle,
                    onBack: _onBack,
                  ),
                  const SizedBox(height: 16),
                  AppSurfaceCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          FLucideIcons.alertCircle,
                          size: 36,
                          color: tokens.crimson,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.editChildLoadError,
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          localizeError(error, l10n),
                          textAlign: TextAlign.center,
                          style: typography.body.sm.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FButton(
                          key: const Key('edit_child_retry_button'),
                          onPress: () => ref.invalidate(
                            childDetailProvider(widget.childId),
                          ),
                          prefix: const Icon(FLucideIcons.refreshCw, size: 16),
                          child: Text(l10n.commonRetry),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          data: (child) {
            _initializeWithChild(child);

            return SingleChildScrollView(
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
                      _FormHeaderRow(
                        title: l10n.editChildTitle,
                        subtitle: child.medicalRecordId,
                        onBack: _onBack,
                      ),
                      const SizedBox(height: 20),

                      if (_errorMessage != null) ...[
                        AppAlertBanner(
                          key: const Key('edit_child_error_banner'),
                          tone: AppAlertTone.danger,
                          message: _errorMessage!(context.l10n),
                        ),
                        const SizedBox(height: 20),
                      ],

                      _DemographicsAndWilayahCard(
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
                        onWilayahChanged: (leafWilayah) {
                          setState(() {
                            _childWilayahId = leafWilayah?.id;
                          });
                        },
                      ),
                      const SizedBox(height: 20),

                      FButton(
                        key: const Key('edit_child_save_button'),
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
                        onPress: _isSubmitting ? null : _submit,
                        prefix: _isSubmitting
                            ? const FCircularProgress()
                            : const Icon(FLucideIcons.check, size: 16),
                        child: Text(
                          _isSubmitting
                              ? l10n.editChildSaving
                              : l10n.editChildSaveChanges,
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

class _FormHeaderRow extends StatelessWidget {
  const _FormHeaderRow({
    required this.title,
    this.subtitle,
    required this.onBack,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    return Row(
      children: [
        Semantics(
          button: true,
          label: context.l10n.childFormCancelGoBack,
          child: FTappable(
            onPress: onBack,
            builder: (_, _, child) => child!,
            child: Container(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              alignment: Alignment.center,
              child: Icon(FLucideIcons.arrowLeft, size: 20, color: tokens.ink),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: 20,
                  color: tokens.ink,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty)
                Text(
                  subtitle!,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    color: tokens.inkMuted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DemographicsAndWilayahCard extends StatelessWidget {
  const _DemographicsAndWilayahCard({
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
    required this.onWilayahChanged,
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
  final ValueChanged<Wilayah?> onWilayahChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return AppSurfaceCard(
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
            key: const Key('edit_child_full_name_field'),
            control: FTextFieldControl.managed(controller: nameController),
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
                key: const Key('edit_child_nik_field'),
                control: FTextFieldControl.managed(controller: nikController),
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
                key: const Key('edit_child_dob_picker'),
                label: l10n.childFormDobLabel,
                value: dateOfBirth,
                onChanged: onDateOfBirthChanged,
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
                children: [nikField, const SizedBox(height: 14), dobField],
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
            selected: sex,
            onChanged: onSexChanged,
          ),
          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 340;
              final pobField = FTextFormField(
                key: const Key('edit_child_pob_field'),
                control: FTextFieldControl.managed(controller: pobController),
                label: Text(l10n.childFormPlaceOfBirthLabel),
                hint: l10n.childFormOptionalHint,
                textInputAction: TextInputAction.next,
              );

              final bloodField = FSelect<ChildBloodType?>(
                key: ValueKey('edit_child_blood_dropdown_${l10n.localeName}'),
                label: Text(l10n.childFormBloodTypeLabel),
                hint: l10n.childFormBloodTypeUnknown,
                control: FSelectControl.lifted(
                  value: bloodType,
                  onChange: onBloodTypeChanged,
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
                children: [pobField, const SizedBox(height: 14), bloodField],
              );
            },
          ),
          const SizedBox(height: 14),

          FTextFormField(
            key: const Key('edit_child_disabilities_field'),
            control: FTextFieldControl.managed(
              controller: disabilitiesController,
            ),
            label: Text(l10n.childFormDisabilityLabel),
            hint: l10n.childFormDisabilityHint,
            maxLines: 2,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),

          FTextFormField(
            key: const Key('edit_child_contraindications_field'),
            control: FTextFieldControl.managed(
              controller: contraindicationsController,
            ),
            label: Text(l10n.childFormContraindicationsLabel),
            hint: l10n.childFormContraindicationsHint,
            maxLines: 2,
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: tokens.divider),
          const SizedBox(height: 14),

          CascadingWilayahPicker(
            scope: 'edit_child_domicile',
            keyPrefix: 'edit_child_wilayah_picker_',
            labelText: l10n.childFormDomicileLabel,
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
    final tokens = context.visualTokens;
    final l10n = context.l10n;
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
                        l10n.childFormDuplicateNikTitle,
                        style: style.titleTextStyle,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n.childFormDuplicateNikBody(medicalRecordId),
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
                  onPress: onOpenExisting,
                  child: Flexible(
                    child: Text(
                      l10n.childFormOpenExistingChild(medicalRecordId),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FButton(
                  variant: FButtonVariant.outline,
                  onPress: onClose,
                  child: Text(l10n.commonCancel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
