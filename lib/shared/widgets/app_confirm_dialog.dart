import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import 'app_alert_banner.dart';

/// Scrollable, accessible confirmation dialog following Classic + Plush tokens.
///
/// Wraps title, body, optional inline error banner, and actions inside a single
/// [SingleChildScrollView] so long copy, emails, or 200% text scaling never
/// trap the user with off-screen actions. Actions sit side-by-side when space
/// allows and stack full-width vertically when narrow or scaled.
class AppConfirmDialog extends StatelessWidget {
  const AppConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.onCancel,
    required this.onConfirm,
    this.isDestructive = false,
    this.isBusy = false,
    this.errorMessage,
    this.confirmKey,
    this.cancelKey,
    this.canPop = false,
    this.animation,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final VoidCallback? onCancel;
  final VoidCallback? onConfirm;
  final bool isDestructive;
  final bool isBusy;
  final String? errorMessage;
  final Key? confirmKey;
  final Key? cancelKey;
  final bool canPop;
  final Animation<double>? animation;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final maxDialogHeight = (viewportHeight * 0.85).clamp(240.0, 720.0);

    final dialog = FDialog(
      animation: animation ?? const AlwaysStoppedAnimation<double>(1),
      builder: (dialogContext, style) {
        final cancelButton = FButton.raw(
          key: cancelKey,
          variant: .outline,
          onPress: isBusy ? null : onCancel,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(cancelLabel, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
        );

        final confirmButton = FButton.raw(
          key: confirmKey,
          variant: isDestructive ? .destructive : .primary,
          onPress: isBusy ? null : onConfirm,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isBusy) ...[
                    const FCircularProgress(size: .sm),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(confirmLabel, textAlign: TextAlign.center),
                  ),
                ],
              ),
            ),
          ),
        );

        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxDialogHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: AppTheme.displayTextStyle(
                    dialogContext,
                    fontSize: typography.display.sm.fontSize,
                    color: tokens.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message,
                  style: typography.body.sm.copyWith(
                    color: tokens.inkMuted,
                    height: 1.45,
                  ),
                ),
                if (errorMessage != null && errorMessage!.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  AppAlertBanner(
                    message: errorMessage!,
                    tone: AppAlertTone.danger,
                  ),
                ],
                const SizedBox(height: 20),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale = MediaQuery.textScalerOf(context)
                        .scale(1.0);
                    final canSitSideBySide =
                        constraints.maxWidth >= 320 * textScale;

                    if (canSitSideBySide) {
                      return Row(
                        children: [
                          Expanded(child: cancelButton),
                          const SizedBox(width: 10),
                          Expanded(child: confirmButton),
                        ],
                      );
                    }

                    // Stack full-width when narrow or heavily scaled so labels
                    // wrap completely and remain easy to tap.
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        confirmButton,
                        const SizedBox(height: 8),
                        cancelButton,
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );

    if (canPop) return dialog;
    return PopScope(canPop: false, child: dialog);
  }
}
