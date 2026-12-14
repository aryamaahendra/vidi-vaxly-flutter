import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Prompts Staff when a direct online write times out mid-flight, offering an
/// explicit choice between retrying immediately or saving to the Sync Outbox.
Future<void> showAmbiguousWriteTimeoutDialog(
  BuildContext context, {
  required VoidCallback onSaveToOutbox,
  required VoidCallback onRetry,
}) {
  return showFDialog<void>(
    context: context,
    builder: (dialogContext, style, animation) => FDialog(
      animation: animation,
      builder: (context, style) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Connection Timed Out',
              style: DefaultTextStyle.of(context).style
                  .copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            const Text(
              'The server took too long to respond. Retry now or save to the Sync Outbox to avoid creating a duplicate.',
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
                  child: const Text('Cancel'),
                ),
                FButton(
                  key: const Key('ambiguous_timeout_save_outbox_button'),
                  variant: FButtonVariant.outline,
                  onPress: () {
                    Navigator.of(dialogContext).pop();
                    onSaveToOutbox();
                  },
                  child: const Text('Save to Sync Outbox'),
                ),
                FButton(
                  key: const Key('ambiguous_timeout_retry_button'),
                  onPress: () {
                    Navigator.of(dialogContext).pop();
                    onRetry();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
