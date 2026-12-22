import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';

/// Prompts the user to link a child to an existing guardian found by NIK.
Future<void> showGuardianConflictDialog(
  BuildContext context, {
  required VoidCallback onLinkExisting,
}) {
  return showFDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext, style, animation) {
      final tokens = dialogContext.visualTokens;
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.8;
      return FDialog(
        key: const Key('guardian_conflict_dialog'),
        animation: animation,
        builder: (context, dialogStyle) => ConstrainedBox(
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
                      RemixIcons.alert_line,
                      size: 20,
                      color: tokens.crimson,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.childFormExistingGuardianTitle,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize:
                                  context.theme.typography.body.lg.fontSize,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.childFormExistingGuardianBody,
                            style: dialogStyle.bodyTextStyle.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FButton(
                      key: const Key('guardian_conflict_confirm_button'),
                      onPress: () {
                        Navigator.of(dialogContext).pop();
                        onLinkExisting();
                      },
                      child: Flexible(
                        child: Text(
                          context.l10n.childFormLinkExistingGuardian,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      key: const Key('guardian_conflict_cancel_button'),
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: Text(context.l10n.commonCancel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Prompts the user when a child NIK is already registered.
Future<void> showDuplicateChildNikDialog(
  BuildContext context, {
  required String medicalRecordId,
  required VoidCallback onOpenExisting,
}) {
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) {
      final tokens = dialogContext.visualTokens;
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.8;
      return FDialog(
        key: const Key('duplicate_child_nik_dialog'),
        animation: animation,
        builder: (context, dialogStyle) => ConstrainedBox(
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
                      RemixIcons.alert_line,
                      size: 20,
                      color: tokens.crimson,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.childFormDuplicateNikTitle,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize:
                                  context.theme.typography.body.lg.fontSize,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.l10n.childFormDuplicateNikBody(
                              medicalRecordId,
                            ),
                            style: dialogStyle.bodyTextStyle.copyWith(
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            medicalRecordId,
                            key: const Key('duplicate_child_nik_mrid'),
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize:
                                  context.theme.typography.body.xs.fontSize,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FButton(
                        key: const Key('open_existing_child_button'),
                        onPress: () {
                          Navigator.of(dialogContext).pop();
                          onOpenExisting();
                        },
                        child: Flexible(
                          child: Text(
                            context.l10n.editChildOpenExistingShort,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FButton(
                        variant: FButtonVariant.outline,
                        onPress: () => Navigator.of(dialogContext).pop(),
                        child: Text(context.l10n.commonCancel),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Confirms discarding unsaved child registration changes before leaving.
Future<bool?> showDiscardRegistrationDialog(BuildContext context) {
  return showFDialog<bool>(
    context: context,
    builder: (dialogContext, style, animation) {
      final tokens = dialogContext.visualTokens;
      final maxHeight = MediaQuery.sizeOf(dialogContext).height * 0.75;
      return FDialog(
        key: const Key('discard_registration_dialog'),
        animation: animation,
        builder: (context, dialogStyle) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.childFormDiscardTitle,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: context.theme.typography.body.lg.fontSize,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.childFormDiscardBody,
                  style: dialogStyle.bodyTextStyle.copyWith(height: 1.45),
                ),
                const SizedBox(height: 20),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      key: const Key('discard_registration_keep_button'),
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(false),
                      child: Text(context.l10n.childFormKeepEditing),
                    ),
                    FButton(
                      key: const Key('discard_registration_confirm_button'),
                      variant: FButtonVariant.destructive,
                      onPress: () => Navigator.of(dialogContext).pop(true),
                      child: Text(context.l10n.childFormDiscardConfirm),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
