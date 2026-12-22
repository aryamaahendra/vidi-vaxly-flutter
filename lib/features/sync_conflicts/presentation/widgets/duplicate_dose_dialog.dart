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
  late final List<Map<String, dynamic>> _localImmunizations;
  late final List<Map<String, dynamic>> _existingImmunizations;
  late final Set<int> _selectedIndices;
  late final bool _hasExactMatch;
  bool _submitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _localPayload = decodeConflictJsonMap(widget.item.payloadJson);
    _localImmunizations =
        ((_localPayload['immunizations'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
    _existingImmunizations = decodeConflictJsonList(
      widget.item.existingImmunizationsJson,
    );
    final exactMatches = _findExactDuplicateIndices();
    _hasExactMatch = exactMatches.isNotEmpty;
    // Never fall back to selecting all immunizations when matching is ambiguous.
    _selectedIndices = exactMatches.toSet();
  }

  List<int> _findExactDuplicateIndices() {
    if (_localImmunizations.isEmpty) return const [];

    final existingKeys = <String>{};
    for (final existing in _existingImmunizations) {
      final dose = existing['doseNumber'];
      final vaccineId = existing['vaccineId'] as String?;
      if (vaccineId != null && dose != null) {
        existingKeys.add('$vaccineId:$dose');
      }
    }

    final matched = <int>[];
    for (var i = 0; i < _localImmunizations.length; i++) {
      final item = _localImmunizations[i];
      final key = '${item['vaccineId']}:${item['doseNumber']}';
      if (existingKeys.contains(key)) {
        matched.add(i);
      }
    }
    return matched;
  }

  int _linkedKipiCount(Set<int> indices) {
    final kipiReports = _localPayload['kipiReports'];
    if (kipiReports is! List) return 0;
    final selectedClientIds = <String>{};
    for (final idx in indices) {
      if (idx < 0 || idx >= _localImmunizations.length) continue;
      final clientId = _localImmunizations[idx]['clientId'] as String?;
      if (clientId != null && clientId.isNotEmpty) {
        selectedClientIds.add(clientId);
      }
    }
    if (selectedClientIds.isEmpty) return 0;
    var count = 0;
    for (final report in kipiReports) {
      if (report is Map<String, dynamic>) {
        final refId = report['immunizationClientId'] as String?;
        if (refId != null && selectedClientIds.contains(refId)) {
          count++;
        }
      }
    }
    return count;
  }

  Future<bool> _confirmRemoval(int doseCount, int kipiCount) async {
    final confirmed = await showFDialog<bool>(
      context: context,
      builder: (dialogContext, style, animation) => FDialog(
        animation: animation,
        builder: (ctx, dialogStyle) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  ctx.l10n.syncDuplicateDoseConfirmTitle,
                  style: AppTheme.displayTextStyle(
                    ctx,
                    fontSize: ctx.theme.typography.display.xs.fontSize,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  ctx.l10n.syncDuplicateDoseConfirmBody(doseCount, kipiCount),
                  style: dialogStyle.bodyTextStyle.copyWith(height: 1.4),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(false),
                      child: Text(ctx.l10n.commonCancel),
                    ),
                    FButton(
                      key: const Key('duplicate_dose_confirm_remove_button'),
                      variant: FButtonVariant.destructive,
                      onPress: () => Navigator.of(dialogContext).pop(true),
                      child: Text(ctx.l10n.syncDuplicateDoseRemoveButton),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return confirmed == true;
  }

  Future<void> _removeDuplicateDose() async {
    if (_selectedIndices.isEmpty) return;
    final kipiCount = _linkedKipiCount(_selectedIndices);
    if (_selectedIndices.length > 1 || kipiCount > 0 || !_hasExactMatch) {
      final ok = await _confirmRemoval(_selectedIndices.length, kipiCount);
      if (!ok || !mounted) return;
    }

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateDoseRemove(
            operationId: widget.item.operationId,
            indicesToRemove: _selectedIndices.toList()..sort(),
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
    if (_selectedIndices.isEmpty) return;
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      await ref
          .read(syncEngineProvider.notifier)
          .resolveDuplicateDoseOverride(
            operationId: widget.item.operationId,
            indicesToOverride: _selectedIndices.toList()..sort(),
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

  String _vaccineDisplayName(Map<String, dynamic> record) {
    final l10n = context.l10n;
    return (record['vaccineName'] as String?) ??
        (record['vaccineNameSnapshot'] as String?) ??
        (record['vaccineCode'] as String?) ??
        (record['vaccineId'] as String?) ??
        l10n.commonUnknown;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.78;
    final linkedKipiCount = _linkedKipiCount(_selectedIndices);
    final canAct = !_submitting && _selectedIndices.isNotEmpty;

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
                  Icon(
                    RemixIcons.syringe_line,
                    size: 20,
                    color: tokens.crimson,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.syncDuplicateDoseTitle,
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize:
                                context.theme.typography.display.xs.fontSize,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.syncDuplicateDoseSubtitle,
                          style: style.bodyTextStyle.copyWith(height: 1.4),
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
              if (!_hasExactMatch && _localImmunizations.isNotEmpty) ...[
                AppAlertBanner(
                  key: const Key('duplicate_dose_ambiguous_banner'),
                  tone: AppAlertTone.warning,
                  message: l10n.syncDuplicateDoseAmbiguousWarning,
                ),
                const SizedBox(height: 12),
              ],
              if (_localImmunizations.isNotEmpty) ...[
                Text(
                  l10n.syncDuplicateDoseSelectTitle,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: context.theme.typography.body.md.fontSize,
                  ),
                ),
                const SizedBox(height: 8),
                for (var i = 0; i < _localImmunizations.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final entry = _localImmunizations[i];
                      final selected = _selectedIndices.contains(i);
                      final label =
                          '${_vaccineDisplayName(entry)} · ${l10n.syncDuplicateDoseValue('${entry['doseNumber'] ?? '?'}')}';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Semantics(
                          checked: selected,
                          child: FTappable(
                            key: Key('duplicate_dose_select_$i'),
                            onPress: _submitting
                                ? null
                                : () {
                                    setState(() {
                                      if (selected) {
                                        _selectedIndices.remove(i);
                                      } else {
                                        _selectedIndices.add(i);
                                      }
                                    });
                                  },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: selected
                                    ? tokens.coralSoft
                                    : tokens.paperAlt,
                                borderRadius: BorderRadius.circular(
                                  tokens.innerRadius,
                                ),
                                border: Border.all(
                                  color: selected
                                      ? tokens.crimson
                                      : tokens.borderColor,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    selected
                                        ? RemixIcons.checkbox_line
                                        : RemixIcons.checkbox_blank_line,
                                    size: 18,
                                    color: selected
                                        ? tokens.crimson
                                        : tokens.inkMuted,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      label,
                                      style: context.theme.typography.body.sm
                                          .copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: tokens.ink,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                if (linkedKipiCount > 0) ...[
                  AppAlertBanner(
                    key: const Key('duplicate_dose_kipi_warning'),
                    tone: AppAlertTone.warning,
                    message: l10n.syncDuplicateDoseKipiWarning(linkedKipiCount),
                  ),
                  const SizedBox(height: 12),
                ],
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
                          value: _vaccineDisplayName(record),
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
                          value: formatConflictDate(
                            (record['administeredAt'] as String?) ??
                                (record['visitDate'] as String?),
                            l10n,
                          ),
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
                    onPress: canAct ? _removeDuplicateDose : null,
                    child: Text(l10n.syncDuplicateDoseRemoveButton),
                  ),
                  FButton(
                    key: const Key('duplicate_dose_override_button'),
                    onPress: canAct ? _overrideDuplicate : null,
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
