import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/sync/sync_constants.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../l10n/app_localizations.dart';

import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/visit.dart';

/// Formats an ISO-8601 date/timestamp string into a localized calendar date
/// when parseable, falling back to the raw value or an em dash.
String formatConflictDate(String? raw, AppLocalizations l10n) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return formatUtcDate(toUtcMidnight(parsed), l10n: l10n);
}

String conflictVisitStatus(String? code, AppLocalizations l10n) {
  if (code == null) return l10n.commonUnknown;
  try {
    return VisitStatus.fromString(code).localizedLabel(l10n);
  } on FormatException {
    return l10n.commonUnknown;
  }
}

/// Maps a coded sync outbox `errorCode` to a localized explanation without
/// ever leaking raw server error prose into the UI.
String localizeSyncErrorCode(String? errorCode, AppLocalizations l10n) {
  return switch (errorCode) {
    SyncErrorCode.versionConflict => l10n.syncErrorVersionConflict,
    SyncErrorCode.duplicateChildNik => l10n.syncErrorDuplicateChildNik,
    SyncErrorCode.duplicateGuardianNik => l10n.syncErrorDuplicateGuardianNik,
    SyncErrorCode.duplicateImmunizationDose => l10n.syncErrorDuplicateDose,
    SyncErrorCode.visitAlreadyCommitted => l10n.syncErrorVisitAlreadyCommitted,
    'UPSTREAM_FAILED' => l10n.syncErrorUpstreamFailed,
    _ => l10n.syncErrorGeneric,
  };
}

/// Safely decodes a JSON object string into a mutable map.
Map<String, dynamic> decodeConflictJsonMap(String? raw) {
  if (raw == null || raw.isEmpty) return <String, dynamic>{};
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return Map<String, dynamic>.from(decoded);
    }
  } catch (_) {}
  return <String, dynamic>{};
}

/// Safely decodes a JSON array string into a list of maps.
List<Map<String, dynamic>> decodeConflictJsonList(String? raw) {
  if (raw == null || raw.isEmpty) return const [];
  try {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded.whereType<Map<String, dynamic>>().toList();
    }
  } catch (_) {}
  return const [];
}

/// Key-value metadata row used inside conflict resolution dialogs.
class ConflictMetadataRow extends StatelessWidget {
  const ConflictMetadataRow({
    super.key,
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final labelStyle = typography.body.sm.copyWith(color: tokens.inkMuted);
    final valueStyle = mono
        ? AppTheme.monoTextStyle(
            context,
            fontSize: typography.body.sm.fontSize,
            color: tokens.ink,
          )
        : typography.body.sm.copyWith(color: tokens.ink, height: 1.4);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack = constraints.maxWidth < 300 || textScale >= 1.3;
          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: labelStyle),
                const SizedBox(height: 2),
                Text(value, style: valueStyle),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 88, maxWidth: 112),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: Text(label, style: labelStyle),
                ),
              ),
              Expanded(child: Text(value, style: valueStyle)),
            ],
          );
        },
      ),
    );
  }
}
