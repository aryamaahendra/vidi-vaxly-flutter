import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/sync/sync_engine.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import 'conflict_dialog_helpers.dart';

/// Guided resolution dialog for `DUPLICATE_IMMUNIZATION_DOSE`.
Future<void> showDuplicateDoseDialog(
  BuildContext context, {
  required SyncOutboxData item,
}) {
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) => _DuplicateDoseDialogBody(
      item: item,
      animation: animation,
      onClose: () => Navigator.of(dialogContext).pop(),
    ),
  );
}

class _DuplicateDoseDialogBody extends ConsumerStatefulWidget {
  const _DuplicateDoseDialogBody({
    required this.item,
    required this.animation,
    required this.onClose,
  });

  final SyncOutboxData item;
  final Animation<double> animation;
  final VoidCallback onClose;

  @override
  ConsumerState<_DuplicateDoseDialogBody> createState() =>
      _DuplicateDoseDialogBodyState();
}

class _DuplicateDoseDialogBodyState
    extends ConsumerState<_DuplicateDoseDialogBody> {
  late final Map<String, dynamic> _localPayload;
  late final List<Map<String, dynamic>> _existingImmunizations;
  late final List<int> _duplicateIndices;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _localPayload = decodeConflictJsonMap(widget.item.payloadJson);
    _existingImmunizations = decodeConflictJsonList(
      widget.item.existingImmunizationsJson,
    );
    _duplicateIndices = _findDuplicatePayloadIndices();
  }

  List<int> _findDuplicatePayloadIndices() {
    final immunizations =
        (_localPayload['immunizations'] as List<dynamic>?) ?? const [];
    if (immunizations.isEmpty) return const [];

    final existingKeys = <String>{};
    for (final existing in _existingImmunizations) {
      final dose = existing['doseNumber'];
      final vaccineId = existing['vaccineId'] as String?;
      if (vaccineId != null && dose != null) {
        existingKeys.add('$vaccineId:$dose');
      }
    }

    final matched = <int>[];
    for (var i = 0; i < immunizations.length; i++) {
      final item = immunizations[i];
      if (item is Map<String, dynamic>) {
        final key = '${item['vaccineId']}:${item['doseNumber']}';
        if (existingKeys.contains(key)) {
          matched.add(i);
        }
      }
    }

    if (matched.isNotEmpty) return matched;
    return List<int>.generate(immunizations.length, (i) => i);
  }

  Future<void> _removeDuplicateDose() async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateDoseRemove(
            operationId: widget.item.operationId,
            indicesToRemove: _duplicateIndices,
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

  Future<void> _overrideDuplicate() async {
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateDoseOverride(operationId: widget.item.operationId);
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
    final l10n = context.l10n;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;

    return FDialog(
      key: const Key('duplicate_dose_dialog'),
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
                  Icon(FLucideIcons.syringe, size: 20, color: tokens.crimson),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.syncDuplicateDoseTitle,
                          style: style.titleTextStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.syncDuplicateDoseSubtitle,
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
                  key: const Key('duplicate_dose_error_banner'),
                  tone: AppAlertTone.danger,
                  message: _errorMessage!,
                ),
                const SizedBox(height: 16),
              ],
              if (_existingImmunizations.isNotEmpty) ...[
                Text(
                  l10n.syncDuplicateDoseExistingTitle,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: context.theme.typography.body.md.fontSize,
                  ),
                ),
                const SizedBox(height: 8),
                for (final record in _existingImmunizations) ...[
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
                        ConflictMetadataRow(
                          label: l10n.syncFieldVaccine,
                          value:
                              (record['vaccineName'] as String?) ??
                              (record['vaccineNameSnapshot'] as String?) ??
                              (record['vaccineCode'] as String?) ??
                              (record['vaccineId'] as String?) ??
                              l10n.commonUnknown,
                        ),
                        ConflictMetadataRow(
                          label: l10n.syncFieldDose,
                          value: l10n.syncDuplicateDoseValue(
                            '${record['doseNumber'] ?? '?'}',
                          ),
                          mono: true,
                        ),
                        ConflictMetadataRow(
                          label: l10n.syncFieldDate,
                          value:
                              (record['administeredAt'] as String?) ??
                              (record['visitDate'] as String?) ??
                              '—',
                          mono: true,
                        ),
                        ConflictMetadataRow(
                          label: l10n.syncFieldFacility,
                          value:
                              (record['facilityName'] as String?) ??
                              ((record['facility']
                                      as Map<String, dynamic>?)?['name']
                                  as String?) ??
                              '—',
                        ),
                        ConflictMetadataRow(
                          label: l10n.syncFieldVisitStatus,
                          value: conflictVisitStatus(
                            (record['visitStatus'] ?? record['status'])
                                as String?,
                            l10n,
                          ),
                          mono: true,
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
                    key: const Key('duplicate_dose_remove_button'),
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : _removeDuplicateDose,
                    child: Text(l10n.syncDuplicateDoseRemoveButton),
                  ),
                  FButton(
                    key: const Key('duplicate_dose_override_button'),
                    onPress: _submitting ? null : _overrideDuplicate,
                    child: Text(l10n.syncDuplicateDoseOverrideButton),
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
