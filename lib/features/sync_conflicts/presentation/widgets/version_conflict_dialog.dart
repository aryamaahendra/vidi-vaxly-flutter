import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/update_child_request.dart';
import '../../../../shared/models/update_visit_request.dart';
import '../../../../shared/widgets/app_segmented_control.dart';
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
    required this.localValue,
    required this.serverValue,
    required this.isNumeric,
    required this.isBool,
  }) : controller = TextEditingController(text: localValue);

  final String key;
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

  String? _nestedDataSummary(AppLocalizations l10n) {
    final parts = <String>[];
    final localImms = _localPayload['immunizations'];
    final serverImms = _serverRecord['immunizations'];
    if (localImms is List || serverImms is List) {
      parts.add(
        l10n.syncVersionConflictNestedImmunizations(
          localImms is List ? localImms.length : 0,
          serverImms is List ? serverImms.length : 0,
        ),
      );
    }
    if (_localPayload['growthMeasurement'] is Map ||
        _serverRecord['growthMeasurement'] is Map) {
      parts.add(l10n.syncVersionConflictNestedGrowth);
    }
    final localKipi = _localPayload['kipiReports'];
    final serverKipi = _serverRecord['kipiReports'];
    if (localKipi is List || serverKipi is List) {
      parts.add(
        l10n.syncVersionConflictNestedKipi(
          localKipi is List ? localKipi.length : 0,
          serverKipi is List ? serverKipi.length : 0,
        ),
      );
    }
    return parts.isEmpty ? null : parts.join(', ');
  }

  String _displayValue(String key, String value, AppLocalizations l10n) {
    if (value.isEmpty) return '—';
    return key == 'sex' ? localizeGender(value, l10n) : value;
  }

  String _fieldLabel(String key, AppLocalizations l10n) => switch (key) {
    'name' || 'fullName' => l10n.syncFieldFullName,
    'nik' => l10n.syncFieldNik,
    'placeOfBirth' => l10n.syncFieldPlaceOfBirth,
    'dateOfBirth' => l10n.syncFieldDateOfBirth,
    'sex' => l10n.syncFieldSex,
    'bloodType' => l10n.syncFieldBloodType,
    'disability' => l10n.syncFieldDisability,
    'contraindicationNotes' => l10n.syncFieldContraindicationNotes,
    'wilayahId' => l10n.syncFieldWilayahId,
    'visitDate' => l10n.syncFieldVisitDate,
    'growthMeasurement' => l10n.visitGrowthSectionTitle,
    'temperature' => l10n.syncFieldTemperature,
    'isDateEstimated' => l10n.syncFieldDateEstimated,
    _ => key,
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
        final serverVal = _lookupServerValue(field.key);
        final isClearable =
            UpdateChildRequest.clearableFields.contains(field.key) ||
            UpdateVisitRequest.clearableFields.contains(field.key);
        if (field.isBool) {
          merged[field.key] = rawText.toLowerCase() == 'true';
        } else if (rawText.isEmpty &&
            (serverVal == null ||
                _localPayload[field.key] == null ||
                isClearable)) {
          merged[field.key] = null;
        } else if (field.isNumeric) {
          merged[field.key] = num.tryParse(rawText) ?? rawText;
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
        _errorMessage = localizeError(e, context.l10n);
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
        _errorMessage = localizeError(e, context.l10n);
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
    final l10n = context.l10n;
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
                    RemixIcons.git_pull_request_line,
                    size: 20,
                    color: tokens.crimson,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.syncVersionConflictTitle,
                          style: style.titleTextStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.syncVersionConflictSubtitle(
                            _serverVersion,
                            widget.item.baseVersion ?? 1,
                          ),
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
                        l10n.syncVersionConflictServerVisitState,
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: typography.body.md.fontSize,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ConflictMetadataRow(
                        label: l10n.syncFieldStatus,
                        value: conflictVisitStatus(
                          _serverRecord['status'] as String?,
                          l10n,
                        ),
                        mono: true,
                      ),
                      ConflictMetadataRow(
                        label: l10n.syncFieldVersion,
                        value: 'v$_serverVersion',
                        mono: true,
                      ),
                      if (_serverRecord['visitDate'] != null)
                        ConflictMetadataRow(
                          label: l10n.syncFieldVisitDate,
                          value: '${_serverRecord['visitDate']}',
                          mono: true,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ] else ...[
                if (_nestedDataSummary(l10n) case final summary?) ...[
                  AppAlertBanner(
                    key: const Key('version_conflict_nested_notice'),
                    tone: AppAlertTone.warning,
                    message: l10n.syncVersionConflictNestedNotice(summary),
                  ),
                  const SizedBox(height: 12),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      key: const Key('version_conflict_keep_mine'),
                      variant: FButtonVariant.outline,
                      onPress: _submitting ? null : _applyAllMine,
                      child: Text(l10n.syncVersionConflictKeepMine),
                    ),
                    FButton(
                      key: const Key('version_conflict_keep_server'),
                      variant: FButtonVariant.outline,
                      onPress: _submitting ? null : _applyAllServer,
                      child: Text(l10n.syncVersionConflictKeepServer),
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
                          _fieldLabel(field.key, l10n),
                          style: typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ConflictMetadataRow(
                          label: l10n.syncVersionConflictServerLabel,
                          value: _displayValue(
                            field.key,
                            field.serverValue,
                            l10n,
                          ),
                          mono: true,
                        ),
                        ConflictMetadataRow(
                          label: l10n.syncVersionConflictMineLabel,
                          value: _displayValue(
                            field.key,
                            field.localValue,
                            l10n,
                          ),
                          mono: true,
                        ),
                        const SizedBox(height: 8),
                        // Keep wire codes in the merge payload and translate only the options.
                        if (field.key == 'sex')
                          AppSegmentedControl<String>(
                            key: const Key('version_conflict_field_sex'),
                            options: [
                              for (final sex in ChildSex.values)
                                AppSegmentOption(
                                  value: sex.toWire(),
                                  label: sex.localizedLabel(l10n),
                                ),
                            ],
                            selected: field.controller.text,
                            enabled: !_submitting,
                            onChanged: (code) =>
                                setState(() => field.controller.text = code),
                          )
                        else
                          FTextField(
                            key: Key('version_conflict_field_${field.key}'),
                            control: FTextFieldControl.managed(
                              controller: field.controller,
                            ),
                            hint: l10n.syncVersionConflictMergedHint,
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
                    child: Text(l10n.commonCancel),
                  ),
                  FButton(
                    key: const Key('version_conflict_discard_local'),
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : _discardLocal,
                    child: Text(l10n.syncVersionConflictDiscardLocal),
                  ),
                  FButton(
                    key: const Key('version_conflict_resubmit'),
                    onPress: _submitting ? null : _submitMerged,
                    child: Text(
                      _submitting
                          ? l10n.syncVersionConflictResubmitting
                          : (widget.item.type == 'commit_visit'
                                ? l10n.syncVersionConflictKeepMineRetryCommit
                                : l10n.syncVersionConflictSaveAndResubmit),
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
