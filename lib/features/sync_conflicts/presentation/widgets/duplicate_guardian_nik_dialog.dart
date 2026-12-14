import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import 'conflict_dialog_helpers.dart';

/// Guided resolution dialog for `DUPLICATE_GUARDIAN_NIK`.
Future<void> showDuplicateGuardianNikDialog(
  BuildContext context, {
  required SyncOutboxData item,
}) {
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) =>
        _DuplicateGuardianNikDialogBody(
          item: item,
          animation: animation,
          onClose: () => Navigator.of(dialogContext).pop(),
        ),
  );
}

class _DuplicateGuardianNikDialogBody extends ConsumerStatefulWidget {
  const _DuplicateGuardianNikDialogBody({
    required this.item,
    required this.animation,
    required this.onClose,
  });

  final SyncOutboxData item;
  final Animation<double> animation;
  final VoidCallback onClose;

  @override
  ConsumerState<_DuplicateGuardianNikDialogBody> createState() =>
      _DuplicateGuardianNikDialogBodyState();
}

class _DuplicateGuardianNikDialogBodyState
    extends ConsumerState<_DuplicateGuardianNikDialogBody> {
  late final Map<String, dynamic> _localPayload;
  late final Map<String, dynamic> _serverRecord;
  late final TextEditingController _nikController;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _localPayload = decodeConflictJsonMap(widget.item.payloadJson);
    _serverRecord = decodeConflictJsonMap(widget.item.serverRecordJson);
    final guardian =
        (_localPayload['guardian'] as Map<String, dynamic>?) ?? const {};
    _nikController = TextEditingController(
      text: (guardian['nik'] as String?) ?? '',
    );
  }

  @override
  void dispose() {
    _nikController.dispose();
    super.dispose();
  }

  Future<void> _linkExistingGuardian() async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateGuardianNikLinkExisting(
            operationId: widget.item.operationId,
          );
      if (!mounted) return;
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is AppException
            ? e.message
            : 'Failed to link existing guardian. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _editNikAndResubmit() async {
    final trimmedNik = _nikController.text.trim();
    if (!RegExp(r'^\d{16}$').hasMatch(trimmedNik)) {
      setState(() => _errorMessage = 'NIK must be exactly 16 digits.');
      return;
    }
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateGuardianNikEditNik(
            operationId: widget.item.operationId,
            newNik: trimmedNik,
          );
      if (!mounted) return;
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is AppException
            ? e.message
            : 'Failed to update guardian NIK. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    final existingName = (_serverRecord['name'] as String?) ?? 'Unknown';
    final existingNik = (_serverRecord['nik'] as String?) ?? '—';
    final existingPhone = (_serverRecord['phone'] as String?) ?? '—';
    final existingAddress = (_serverRecord['address'] as String?) ?? '—';
    final wilayahMap = _serverRecord['wilayah'] as Map<String, dynamic>?;
    final existingWilayah =
        (wilayahMap?['name'] as String?) ??
        (_serverRecord['wilayahId'] as String?) ??
        '—';

    return FDialog(
      key: const Key('duplicate_guardian_nik_dialog'),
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
                  Icon(FLucideIcons.users, size: 20, color: tokens.crimson),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Duplicate Guardian NIK',
                          style: style.titleTextStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'A guardian profile with this NIK already exists. Link the existing guardian or correct the NIK.',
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
                  key: const Key('duplicate_guardian_nik_error_banner'),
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
                      'Existing Guardian Profile',
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: typography.body.md.fontSize,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ConflictMetadataRow(label: 'Name', value: existingName),
                    ConflictMetadataRow(
                      label: 'NIK',
                      value: existingNik,
                      mono: true,
                    ),
                    ConflictMetadataRow(
                      label: 'Phone',
                      value: existingPhone,
                      mono: true,
                    ),
                    ConflictMetadataRow(
                      label: 'Address',
                      value: existingAddress,
                    ),
                    ConflictMetadataRow(
                      label: 'Wilayah',
                      value: existingWilayah,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FButton(
                key: const Key('duplicate_guardian_link_button'),
                onPress: _submitting ? null : _linkExistingGuardian,
                child: const Flexible(
                  child: Text(
                    'Link Existing Guardian',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: tokens.divider),
              const SizedBox(height: 16),
              Text(
                'Or Correct Guardian NIK',
                style: typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              const SizedBox(height: 8),
              FTextField(
                key: const Key('duplicate_guardian_nik_input'),
                control: FTextFieldControl.managed(controller: _nikController),
                hint: '16-digit guardian NIK',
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
                    child: const Text('Cancel'),
                  ),
                  FButton(
                    key: const Key('duplicate_guardian_edit_nik_button'),
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : _editNikAndResubmit,
                    child: const Text('Update NIK & Resubmit'),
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
