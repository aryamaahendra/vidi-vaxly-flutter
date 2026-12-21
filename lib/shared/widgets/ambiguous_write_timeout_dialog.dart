import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';

/// Prompts Staff when a direct online write times out mid-flight, offering an
/// explicit choice between retrying immediately or saving to the Sync Outbox.
Future<void> showAmbiguousWriteTimeoutDialog(
  BuildContext context, {
  required VoidCallback onSaveToOutbox,
  required VoidCallback onRetry,
}) {
  final l10n = context.l10n;
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) => FDialog(
      animation: animation,
      builder: (context, dialogStyle) {
        final maxHeight = MediaQuery.sizeOf(context).height * 0.75;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.timeoutDialogTitle,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: context.theme.typography.body.lg.fontSize,
                    color: context.visualTokens.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.errorAmbiguousWriteTimeout,
                  style: dialogStyle.bodyTextStyle.copyWith(height: 1.45),
                ),
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FButton(
                      key: const Key('ambiguous_timeout_cancel_button'),
                      variant: FButtonVariant.outline,
                      onPress: () => Navigator.of(dialogContext).pop(),
                      child: Text(l10n.commonCancel),
                    ),
                    FButton(
                      key: const Key('ambiguous_timeout_save_outbox_button'),
                      variant: FButtonVariant.outline,
                      onPress: () {
                        Navigator.of(dialogContext).pop();
                        onSaveToOutbox();
                      },
                      child: Text(l10n.timeoutDialogSaveToOutbox),
                    ),
                    FButton(
                      key: const Key('ambiguous_timeout_retry_button'),
                      onPress: () {
                        Navigator.of(dialogContext).pop();
                        onRetry();
                      },
                      child: Text(l10n.commonRetry),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
