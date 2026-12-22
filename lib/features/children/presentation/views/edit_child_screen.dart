import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/update_child_request.dart';
import '../../../../shared/models/wilayah.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/ambiguous_write_timeout_dialog.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/children_providers.dart';
import '../widgets/edit_child_demographics_card.dart';
import '../widgets/edit_child_form_header.dart';
import '../widgets/register_child_dialogs.dart';

/// Screen for updating child demographic info and administrative domicile
/// (`/children/:id/edit`), matching `ChildFormPage.tsx` (mode: 'edit').
class EditChildScreen extends ConsumerStatefulWidget {
  const EditChildScreen({super.key, required this.childId});

  final String childId;

  @override
  ConsumerState<EditChildScreen> createState() => _EditChildScreenState();
}

class _EditChildScreenState extends ConsumerState<EditChildScreen> {
  final _formKey = GlobalKey<FormState>();
  final _errorBannerKey = GlobalKey();
  final _scrollController = ScrollController();

  final _childNameController = TextEditingController();
  final _childNikController = TextEditingController();
  final _placeOfBirthController = TextEditingController();
  final _disabilitiesController = TextEditingController();
  final _contraindicationsController = TextEditingController();

  late final String _wilayahScope;

  DateTime? _dateOfBirth;
  ChildSex _sex = ChildSex.female;
  ChildBloodType? _bloodType;
  String? _childWilayahId;

  // Original nullable values so we only emit explicit JSON `null` clears when
  // the user actually clears a previously populated field.
  String? _originalNik;
  String? _originalPlaceOfBirth;
  ChildBloodType? _originalBloodType;
  String? _originalDisability;
  String? _originalContraindications;

  bool _isInitialized = false;
  bool _isSubmitting = false;
  // Resolve the message on rebuild because tabs retain state across locale changes.
  String Function(AppLocalizations)? _errorMessage;

  @override
  void initState() {
    super.initState();
    _wilayahScope =
        'edit_child_domicile_${widget.childId}_${identityHashCode(this)}';
  }

  @override
  void dispose() {
    _scrollController.dispose();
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

    _originalNik = child.nik?.trim();
    _originalPlaceOfBirth = child.placeOfBirth?.trim();
    _originalBloodType = child.bloodType;
    _originalDisability = child.disability?.trim();
    _originalContraindications = child.contraindicationNotes?.trim();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final childWilayah = child.wilayah;
      final targetLevel =
          childWilayah.level != null && childWilayah.level!.isNotEmpty
          ? WilayahLevel.fromString(childWilayah.level!)
          : WilayahLevel.desaKelurahan;

      ref
          .read(wilayahCascadeFamily(_wilayahScope).notifier)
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

  void _setErrorAndReveal(String Function(AppLocalizations) messageBuilder) {
    setState(() {
      _errorMessage = messageBuilder;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bannerContext = _errorBannerKey.currentContext;
      if (bannerContext != null) {
        final disableAnimations = MediaQuery.disableAnimationsOf(context);
        Scrollable.ensureVisible(
          bannerContext,
          duration: disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 250),
          alignment: 0.1,
        );
      } else if (_scrollController.hasClients) {
        final disableAnimations = MediaQuery.disableAnimationsOf(context);
        if (disableAnimations) {
          _scrollController.jumpTo(0);
        } else {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      }
    });
  }

  UpdateChildRequest _buildRequest(String selectedLeafId) {
    final nik = _childNikController.text.trim();
    final pob = _placeOfBirthController.text.trim();
    final disability = _disabilitiesController.text.trim();
    final contraindications = _contraindicationsController.text.trim();

    final clearedFields = <String>{
      if (nik.isEmpty && _originalNik != null && _originalNik!.isNotEmpty)
        'nik',
      if (pob.isEmpty &&
          _originalPlaceOfBirth != null &&
          _originalPlaceOfBirth!.isNotEmpty)
        'placeOfBirth',
      if (_bloodType == null && _originalBloodType != null) 'bloodType',
      if (disability.isEmpty &&
          _originalDisability != null &&
          _originalDisability!.isNotEmpty)
        'disability',
      if (contraindications.isEmpty &&
          _originalContraindications != null &&
          _originalContraindications!.isNotEmpty)
        'contraindicationNotes',
    };

    return UpdateChildRequest(
      name: _childNameController.text.trim(),
      nik: nik.isNotEmpty ? nik : null,
      placeOfBirth: pob.isNotEmpty ? pob : null,
      dateOfBirth: _dateOfBirth,
      sex: _sex,
      bloodType: _bloodType,
      disability: disability.isNotEmpty ? disability : null,
      contraindicationNotes: contraindications.isNotEmpty
          ? contraindications
          : null,
      wilayahId: selectedLeafId,
      clearedFields: clearedFields,
    );
  }

  Future<void> _submit() async {
    setState(() {
      _errorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_dateOfBirth == null) {
      _setErrorAndReveal((strings) => strings.childFormDobRequired);
      return;
    }

    final wilayahState = ref.read(wilayahCascadeFamily(_wilayahScope));
    final selectedLeafId = wilayahState.leafWilayahId ?? _childWilayahId;

    if (selectedLeafId == null || selectedLeafId.isEmpty) {
      _setErrorAndReveal((strings) => strings.childFormDomicileRequired);
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final request = _buildRequest(selectedLeafId);

    try {
      final result = await ref
          .read(childActionsControllerProvider)
          .updateChild(widget.childId, request);

      if (!mounted) return;

      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => result.queuedOffline
              ? l10n.editChildSavedOutbox(result.child.name)
              : l10n.editChildUpdatedSuccess(result.child.name),
        ),
        icon: const Icon(RemixIcons.check_line),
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
          showDuplicateChildNikDialog(
            context,
            medicalRecordId: medicalRecordId,
            onOpenExisting: () =>
                _openExistingChildFromConflict(medicalRecordId),
          );
          return;
        }
      }
      _setErrorAndReveal((strings) => localizeError(e, strings));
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
      onRetry: _submit,
    );
  }

  Future<void> _submitWithOutbox(UpdateChildRequest request) async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final result = await ref
          .read(childActionsControllerProvider)
          .updateChild(widget.childId, request, forceOutbox: true);
      if (!mounted) return;
      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => l10n.editChildSavedOutbox(result.child.name),
        ),
        icon: const Icon(RemixIcons.check_line),
      );
      _onBack();
    } catch (e) {
      if (!mounted) return;
      _setErrorAndReveal((strings) => localizeError(e, strings));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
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
        _setErrorAndReveal(
          (strings) => strings.childFormOpenExistingFailed(medicalRecordId),
        );
      }
    } catch (_) {
      if (!mounted) return;
      _setErrorAndReveal(
        (strings) => strings.childFormOpenExistingFailed(medicalRecordId),
      );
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
          error: (error, _) {
            final isNotFound =
                error is AppException && error.code == AppErrorCode.notFound;
            return SingleChildScrollView(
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
                    EditChildFormHeader(
                      title: isNotFound
                          ? l10n.childDetailNotFoundTitle
                          : l10n.editChildTitle,
                      onBack: _onBack,
                    ),
                    const SizedBox(height: 16),
                    AppSurfaceCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            RemixIcons.error_warning_line,
                            size: 22,
                            color: tokens.crimson,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isNotFound
                                ? l10n.childDetailNotFoundTitle
                                : l10n.editChildLoadError,
                            textAlign: TextAlign.center,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: typography.body.lg.fontSize,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            localizeError(error, l10n),
                            textAlign: TextAlign.center,
                            style: typography.body.sm.copyWith(
                              color: tokens.inkMuted,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: FButton(
                              key: const Key('edit_child_retry_button'),
                              onPress: () => ref.invalidate(
                                childDetailProvider(widget.childId),
                              ),
                              prefix: const Icon(
                                RemixIcons.refresh_line,
                                size: 16,
                              ),
                              child: Text(l10n.commonRetry),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
          data: (child) {
            _initializeWithChild(child);

            return SingleChildScrollView(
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
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EditChildFormHeader(
                        title: l10n.editChildTitle,
                        subtitle: child.medicalRecordId,
                        onBack: _onBack,
                      ),
                      const SizedBox(height: 20),
                      if (_errorMessage != null) ...[
                        Container(
                          key: _errorBannerKey,
                          child: AppAlertBanner(
                            key: const Key('edit_child_error_banner'),
                            tone: AppAlertTone.danger,
                            message: _errorMessage!(context.l10n),
                          ),
                        ),
                        const SizedBox(height: 20),
                      ],
                      EditChildDemographicsCard(
                        wilayahScope: _wilayahScope,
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
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: FButton(
                          key: const Key('edit_child_save_button'),
                          size: FButtonSizeVariant.lg,
                          style: .delta(
                            decoration: .delta([
                              .all(
                                .value(
                                  BoxDecoration(
                                    color: context.theme.colors.primary,
                                    borderRadius: BorderRadius.circular(
                                      tokens.buttonRadius,
                                    ),
                                    border: Border.all(
                                      color: tokens.borderColor,
                                      width: tokens.borderWidth,
                                    ),
                                  ),
                                ),
                              ),
                            ]),
                          ),
                          onPress: _isSubmitting ? null : _submit,
                          prefix: _isSubmitting
                              ? const FCircularProgress()
                              : const Icon(RemixIcons.check_line, size: 16),
                          child: Text(
                            _isSubmitting
                                ? l10n.editChildSaving
                                : l10n.editChildSaveChanges,
                          ),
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
