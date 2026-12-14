import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import 'conflict_dialog_helpers.dart';

/// Guided resolution dialog for `VERSION_CONFLICT` on `update_child`,
/// `update_visit`, or `commit_visit`.
Future<void> showVersionConflictDialog(
  BuildContext context, {
  required SyncOutboxData item,
}) {
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) => _VersionConflictDialogBody(
      item: item,
      animation: animation,
      onClose: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

class _EditableFieldSpec {
  _EditableFieldSpec({
    required this.key,
    required this.label,
    required this.localValue,
    required this.serverValue,
    required this.isNumeric,
    required this.isBool,
  }) : controller = TextEditingController(text: localValue);

  final String key;
  final String label;
  final String localValue;
  final String serverValue;
  final bool isNumeric;
  final bool isBool;
  final TextEditingController controller;
}

class _VersionConflictDialogBody extends ConsumerStatefulWidget {
  const _VersionConflictDialogBody({
    required this.item,
    required this.animation,
    required this.onClose,
  });

  final SyncOutboxData item;
  final Animation<double> animation;
  final VoidCallback onClose;

  @override
  ConsumerState<_VersionConflictDialogBody> createState() =>
      _VersionConflictDialogBodyState();
}

class _VersionConflictDialogBodyState
    extends ConsumerState<_VersionConflictDialogBody> {
  late final Map<String, dynamic> _localPayload;
  late final Map<String, dynamic> _serverRecord;
  late final int _serverVersion;
  late final List<_EditableFieldSpec> _fields;
  bool _submitting = false;
  String? _errorMessage;

  static const _fieldLabels = <String, String>{
    'name': 'Full Name',
    'fullName': 'Full Name',
    'nik': 'NIK',
    'placeOfBirth': 'Place of Birth',
    'dateOfBirth': 'Date of Birth',
    'sex': 'Sex',
    'bloodType': 'Blood Type',
    'disability': 'Disability',
    'contraindicationNotes': 'Contraindication Notes',
    'wilayahId': 'Wilayah ID',
    'visitDate': 'Visit Date',
    'temperature': 'Temperature (°C)',
    'isDateEstimated': 'Date Estimated',
  };

  @override
  void initState() {
    super.initState();
    _localPayload = decodeConflictJsonMap(widget.item.payloadJson);
    _serverRecord = decodeConflictJsonMap(widget.item.serverRecordJson);
    _serverVersion =
        (_serverRecord['version'] as num?)?.toInt() ??
        ((widget.item.baseVersion ?? 1) + 1);
    _fields = _buildFieldSpecs();
  }

  List<_EditableFieldSpec> _buildFieldSpecs() {
    if (widget.item.type == 'commit_visit') {
      return const [];
    }

    final specs = <_EditableFieldSpec>[];
    for (final entry in _localPayload.entries) {
      final key = entry.key;
      final val = entry.value;
      if (val is Map || val is List) continue;
      if (key == 'clientId' ||
          key == 'visitClientId' ||
          key == 'childClientId') {
        continue;
      }

      final serverVal = _lookupServerValue(key);
      specs.add(
        _EditableFieldSpec(
          key: key,
          label: _fieldLabels[key] ?? key,
          localValue: val?.toString() ?? '',
          serverValue: serverVal?.toString() ?? '',
          isNumeric: val is num || serverVal is num,
          isBool: val is bool || serverVal is bool,
        ),
      );
    }
    return specs;
  }

  Object? _lookupServerValue(String key) {
    if (_serverRecord.containsKey(key)) return _serverRecord[key];
    if (key == 'name') return _serverRecord['fullName'];
    if (key == 'fullName') return _serverRecord['name'];
    return null;
  }

  void _applyAllMine() {
    setState(() {
      for (final field in _fields) {
        field.controller.text = field.localValue;
      }
    });
  }

  void _applyAllServer() {
    setState(() {
      for (final field in _fields) {
        field.controller.text = field.serverValue;
      }
    });
  }

  Future<void> _submitMerged() async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      final merged = Map<String, dynamic>.from(_localPayload);
      for (final field in _fields) {
        final rawText = field.controller.text.trim();
        if (field.isBool) {
          merged[field.key] = rawText.toLowerCase() == 'true';
        } else if (field.isNumeric) {
          merged[field.key] = num.tryParse(rawText) ?? rawText;
        } else if (rawText.isEmpty && _localPayload[field.key] == null) {
          merged[field.key] = null;
        } else {
          merged[field.key] = rawText;
        }
      }

      await ref
          .read(syncEngineProvider.notifier)
          .resolveVersionConflictKeepMerged(
            operationId: widget.item.operationId,
            updatedPayload: merged,
            serverVersion: _serverVersion,
          );
      if (!mounted) return;
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is AppException
            ? e.message
            : 'Failed to resolve conflict. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _discardLocal() async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveVersionConflictDiscardLocal(
            operationId: widget.item.operationId,
          );
      if (!mounted) return;
      widget.onClose();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is AppException
            ? e.message
            : 'Failed to discard local change. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return FDialog(
      key: const Key('version_conflict_dialog'),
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
                    FLucideIcons.gitCompare,
                    size: 20,
                    color: tokens.crimson,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Resolve Version Conflict',
                          style: style.titleTextStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Server version $_serverVersion is newer than your offline edit (base v${widget.item.baseVersion ?? 1}). Choose values to keep and resubmit.',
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
                  key: const Key('version_conflict_error_banner'),
                  tone: AppAlertTone.danger,
                  message: _errorMessage!,
                ),
                const SizedBox(height: 16),
              ],
              if (widget.item.type == 'commit_visit') ...[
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
                        'Server Visit State',
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: typography.body.md.fontSize,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ConflictMetadataRow(
                        label: 'Status',
                        value:
                            (_serverRecord['status'] as String?) ?? 'Unknown',
                        mono: true,
                      ),
                      ConflictMetadataRow(
                        label: 'Version',
                        value: 'v$_serverVersion',
                        mono: true,
                      ),
                      if (_serverRecord['visitDate'] != null)
                        ConflictMetadataRow(
                          label: 'Visit Date',
                          value: '${_serverRecord['visitDate']}',
                          mono: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      key: const Key('version_conflict_keep_mine'),
                      variant: FButtonVariant.outline,
                      onPress: _submitting ? null : _applyAllMine,
                      child: const Text('Keep Mine'),
                    ),
                    FButton(
                      key: const Key('version_conflict_keep_server'),
                      variant: FButtonVariant.outline,
                      onPress: _submitting ? null : _applyAllServer,
                      child: const Text('Keep Server'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final field in _fields) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: tokens.paperAlt,
                      borderRadius: BorderRadius.circular(tokens.innerRadius),
                      border: Border.all(color: tokens.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          field.label,
                          style: typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ConflictMetadataRow(
                          label: 'Server',
                          value: field.serverValue.isEmpty
                              ? '—'
                              : field.serverValue,
                          mono: true,
                        ),
                        ConflictMetadataRow(
                          label: 'Mine',
                          value: field.localValue.isEmpty
                              ? '—'
                              : field.localValue,
                          mono: true,
                        ),
                        const SizedBox(height: 8),
                        FTextField(
                          key: Key('version_conflict_field_${field.key}'),
                          control: FTextFieldControl.managed(
                            controller: field.controller,
                          ),
                          hint: 'Merged value',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
              const SizedBox(height: 8),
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
                    key: const Key('version_conflict_discard_local'),
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : _discardLocal,
                    child: const Text('Discard Local Edit'),
                  ),
                  FButton(
                    key: const Key('version_conflict_resubmit'),
                    onPress: _submitting ? null : _submitMerged,
                    child: Text(
                      _submitting
                          ? 'Resubmitting…'
                          : (widget.item.type == 'commit_visit'
                                ? 'Keep Mine & Retry Commit'
                                : 'Save & Resubmit'),
                    ),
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
