import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/sync/sync_constants.dart';
import '../../../../l10n/app_localizations.dart';

import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/visit.dart';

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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: mono
                  ? AppTheme.monoTextStyle(
                      context,
                      fontSize: typography.body.sm.fontSize,
                      color: tokens.ink,
                    )
                  : typography.body.sm.copyWith(color: tokens.ink),
            ),
          ),
        ],
      ),
    );
  }
}
