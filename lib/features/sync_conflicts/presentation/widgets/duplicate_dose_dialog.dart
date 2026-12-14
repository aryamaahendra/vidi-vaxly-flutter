import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/errors/app_exception.dart';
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
        _errorMessage = e is AppException
            ? e.message
            : 'Failed to remove duplicate dose. Please try again.';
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
        _errorMessage = e is AppException
            ? e.message
            : 'Failed to override duplicate dose. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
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
                          'Duplicate Immunization Dose',
                          style: style.titleTextStyle,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'The server already has a matching dose recorded. Remove the duplicate dose or confirm a clinically intentional override.',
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
                  'Existing Immunization Records',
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
                          label: 'Vaccine',
                          value:
                              (record['vaccineName'] as String?) ??
                              (record['vaccineNameSnapshot'] as String?) ??
                              (record['vaccineCode'] as String?) ??
                              (record['vaccineId'] as String?) ??
                              'Unknown',
                        ),
                        ConflictMetadataRow(
                          label: 'Dose',
                          value: 'Dose ${record['doseNumber'] ?? '?'}',
                          mono: true,
                        ),
                        ConflictMetadataRow(
                          label: 'Date',
                          value:
                              (record['administeredAt'] as String?) ??
                              (record['visitDate'] as String?) ??
                              '—',
                          mono: true,
                        ),
                        ConflictMetadataRow(
                          label: 'Facility',
                          value:
                              (record['facilityName'] as String?) ??
                              ((record['facility']
                                      as Map<String, dynamic>?)?['name']
                                  as String?) ??
                              '—',
                        ),
                        ConflictMetadataRow(
                          label: 'Visit Status',
                          value:
                              (record['visitStatus'] as String?) ??
                              (record['status'] as String?) ??
                              '—',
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
                    child: const Text('Cancel'),
                  ),
                  FButton(
                    key: const Key('duplicate_dose_remove_button'),
                    variant: FButtonVariant.outline,
                    onPress: _submitting ? null : _removeDuplicateDose,
                    child: const Text('Remove Duplicate Dose'),
                  ),
                  FButton(
                    key: const Key('duplicate_dose_override_button'),
                    onPress: _submitting ? null : _overrideDuplicate,
                    child: const Text('Override & Resubmit'),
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
