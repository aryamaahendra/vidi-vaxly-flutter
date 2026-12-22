import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/utils/clinical_validators.dart';
import 'conflict_dialog_helpers.dart';

/// Guided resolution dialog for `DUPLICATE_CHILD_NIK`.
Future<void> showDuplicateChildNikDialog(
  BuildContext context, {
  required SyncOutboxData item,
}) {
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) => _DuplicateChildNikDialogBody(
      item: item,
      animation: animation,
      onClose: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

class _DuplicateChildNikDialogBody extends ConsumerStatefulWidget {
  const _DuplicateChildNikDialogBody({
    required this.item,
    required this.animation,
    required this.onClose,
  });

  final SyncOutboxData item;
  final Animation<double> animation;
  final VoidCallback onClose;

  @override
  ConsumerState<_DuplicateChildNikDialogBody> createState() =>
      _DuplicateChildNikDialogBodyState();
}

class _DuplicateChildNikDialogBodyState
    extends ConsumerState<_DuplicateChildNikDialogBody> {
  late final Map<String, dynamic> _localPayload;
  late final Map<String, dynamic> _serverRecord;
  late final TextEditingController _nikController;
  bool _confirmedIdentity = false;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _localPayload = decodeConflictJsonMap(widget.item.payloadJson);
    _serverRecord = decodeConflictJsonMap(widget.item.serverRecordJson);
    _nikController = TextEditingController(
      text: (_localPayload['nik'] as String?) ?? '',
    );
  }

  @override
  void dispose() {
    _nikController.dispose();
    super.dispose();
  }

  Future<void> _linkExisting() async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateChildNikLinkExisting(
            operationId: widget.item.operationId,
          );
      if (!mounted) return;
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = localizeError(e, context.l10n);
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editNikAndResubmit() async {
    final trimmedNik = _nikController.text.trim();
    if (!ClinicalValidators.isValidNik(trimmedNik)) {
      setState(() => _errorMessage = context.l10n.syncNikDigitsError);
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateChildNikEditNik(
            operationId: widget.item.operationId,
            newNik: trimmedNik,
          );
      if (!mounted) return;
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = localizeError(e, context.l10n);
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    final existingName =
        (_serverRecord['fullName'] as String?) ??
        (_serverRecord['name'] as String?) ??
        l10n.syncUnknownChild;
    final existingDob = (_serverRecord['dateOfBirth'] as String?) ?? '—';
    final wilayahMap = _serverRecord['wilayah'] as Map<String, dynamic>?;
    final existingWilayah =
        (wilayahMap?['name'] as String?) ??
        (_serverRecord['wilayahName'] as String?) ??
        (_serverRecord['wilayahId'] as String?) ??
        '—';
    final existingNik = (_serverRecord['nik'] as String?) ?? '—';
    final existingMrn = (_serverRecord['medicalRecordId'] as String?) ?? '';

    return FDialog(
      key: const Key('duplicate_child_nik_conflict_dialog'),
      animation: widget.animation,
      builder: (context, style) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    RemixIcons.user_follow_line,
                    size: 20,
                    color: tokens.crimson,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.syncDuplicateChildNikTitle,
                          style: style.titleTextStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.syncDuplicateChildNikSubtitle,
                          style: style.bodyTextStyle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_errorMessage != null) ...[
                AppAlertBanner(
                  key: const Key('duplicate_child_nik_error_banner'),
                  tone: AppAlertTone.danger,
                  message: _errorMessage!,
                ),
                const SizedBox(height: 16),
              ],
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.paperAlt,
                  borderRadius: BorderRadius.circular(tokens.innerRadius),
                  border: Border.all(color: tokens.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.syncDuplicateChildExistingTitle,
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: typography.body.md.fontSize,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ConflictMetadataRow(
                      label: l10n.syncFieldName,
                      value: existingName,
                    ),
                    ConflictMetadataRow(
                      label: l10n.syncFieldDateOfBirth,
                      value: existingDob,
                      mono: true,
                    ),
                    ConflictMetadataRow(
                      label: l10n.syncFieldWilayah,
                      value: existingWilayah,
                    ),
                    ConflictMetadataRow(
                      label: l10n.syncFieldNik,
                      value: existingNik,
                      mono: true,
                    ),
                    if (existingMrn.isNotEmpty)
                      ConflictMetadataRow(
                        label: l10n.syncFieldMrn,
                        value: existingMrn,
                        mono: true,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FCheckbox(
                key: const Key('duplicate_child_confirm_checkbox'),
                label: Text(l10n.syncDuplicateChildConfirmCheckbox),
                value: _confirmedIdentity,
                onChange: (value) => setState(() => _confirmedIdentity = value),
              ),
              const SizedBox(height: 10),
              FButton(
                key: const Key('duplicate_child_link_button'),
                onPress: (!_confirmedIdentity || _submitting)
                    ? null
                    : _linkExisting,
                child: Text(l10n.syncDuplicateChildLinkButton),
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: tokens.divider),
              const SizedBox(height: 16),
              Text(
                l10n.syncDuplicateChildOrEditNik,
                style: typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              FTextField(
                key: const Key('duplicate_child_nik_input'),
                control: FTextFieldControl.managed(controller: _nikController),
                hint: l10n.syncDuplicateChildNikHint,
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  FButton(
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : widget.onClose,
                    child: Text(l10n.commonCancel),
                  ),
                  FButton(
                    key: const Key('duplicate_child_edit_nik_button'),
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : _editNikAndResubmit,
                    child: Text(l10n.syncDuplicateChildEditNikButton),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
