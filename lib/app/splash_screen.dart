import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../core/auth/session_provider.dart';
import '../core/database/outbox_guard_service.dart';
import '../core/l10n/error_localizer.dart';
import '../core/l10n/l10n_extensions.dart';
import '../shared/widgets/app_alert_banner.dart';
import '../shared/widgets/app_confirm_dialog.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/content_constraint.dart';
import 'theme.dart';

/// Screen displayed while checking initial authentication state on cold start,
/// or when cold-start encounters a transient network error (`bootError`).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _isRetrying = false;
  bool _isSigningOut = false;
  int _retryCount = 0;
  String? _signOutError;

  Future<void> _handleRetry() async {
    if (_isRetrying || _isSigningOut) return;
    setState(() {
      _isRetrying = true;
      _signOutError = null;
      _retryCount++;
    });
    try {
      await ref.read(sessionProvider.notifier).retryStartupCheck();
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }

  Future<void> _handleBootErrorSignOut() async {
    if (_isSigningOut || _isRetrying) return;
    setState(() {
      _isSigningOut = true;
      _signOutError = null;
    });

    int pendingCount;
    OutboxGuardService guard;
    try {
      guard = ref.read(outboxGuardServiceProvider);
      pendingCount = await guard.getPendingOutboxCount();
    } catch (_) {
      if (!mounted) return;
      // Never default to 0 on failure: signing out without knowing whether
      // unsynced records exist could permanently lose clinical data.
      setState(() {
        _isSigningOut = false;
        _signOutError = context.l10n.outboxCheckFailed;
      });
      return;
    }

    if (!mounted) return;

    if (pendingCount == 0) {
      try {
        await guard.discardAndClearLocalData();
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isSigningOut = false;
          _signOutError = context.l10n.outboxCleanupFailed;
        });
        return;
      }
      if (!mounted) return;
      await ref.read(sessionProvider.notifier).logout();
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
      return;
    }

    setState(() => _isSigningOut = false);

    await showFDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext, style, animation) => _PendingOutboxSignOutDialog(
        pendingCount: pendingCount,
        animation: animation,
        onDiscardAndSignOut: () async {
          await guard.discardAndClearLocalData();
          if (!mounted) return;
          await ref.read(sessionProvider.notifier).logout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sessionState = ref.watch(sessionProvider);
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: switch (sessionState) {
          SessionBootError(:final error) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ContentConstraint(
                maxWidth: 400,
                child: AppSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: ExcludeSemantics(
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: tokens.coralSoft,
                              borderRadius: BorderRadius.circular(
                                tokens.innerRadius,
                              ),
                              border: Border.all(
                                color: tokens.borderColor,
                                width: tokens.borderWidth,
                              ),
                            ),
                            child: Icon(
                              RemixIcons.cloud_off_line,
                              size: 22,
                              color: tokens.crimson,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Semantics(
                        key: ValueKey('splash_boot_error_$_retryCount'),
                        liveRegion: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.splashConnectionFailed,
                              style: AppTheme.displayTextStyle(
                                context,
                                fontSize: typography.display.lg.fontSize,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              error != null
                                  ? localizeError(error, l10n)
                                  : l10n.errorNetwork,
                              style: typography.body.md.copyWith(
                                color: tokens.inkMuted,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_signOutError != null) ...[
                        const SizedBox(height: 16),
                        AppAlertBanner(
                          message: _signOutError!,
                          tone: AppAlertTone.danger,
                        ),
                      ],
                      const SizedBox(height: 24),
                      FButton(
                        size: FButtonSizeVariant.lg,
                        onPress: (_isRetrying || _isSigningOut)
                            ? null
                            : _handleRetry,
                        prefix: const Icon(RemixIcons.refresh_line, size: 18),
                        child: Text(l10n.commonRetry),
                      ),
                      const SizedBox(height: 10),
                      FButton(
                        variant: FButtonVariant.outline,
                        size: FButtonSizeVariant.lg,
                        onPress: (_isRetrying || _isSigningOut)
                            ? null
                            : _handleBootErrorSignOut,
                        prefix: _isSigningOut
                            ? const FCircularProgress(size: .sm)
                            : const Icon(
                                RemixIcons.logout_box_r_line,
                                size: 18,
                              ),
                        child: Text(l10n.commonSignOut),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _ => LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 48).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(
                              tokens.brandMarkRadius,
                            ),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: tokens.borderWidth,
                            ),
                          ),
                          child: const BrandMark(size: 44),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'AlDol',
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: typography.display.xl.fontSize,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.splashVerifyingSession,
                        textAlign: TextAlign.center,
                        style: typography.body.sm.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: FCircularProgress(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        },
      ),
    );
  }
}

class _PendingOutboxSignOutDialog extends StatefulWidget {
  const _PendingOutboxSignOutDialog({
    required this.pendingCount,
    required this.animation,
    required this.onDiscardAndSignOut,
  });

  final int pendingCount;
  final Animation<double> animation;
  final Future<void> Function() onDiscardAndSignOut;

  @override
  State<_PendingOutboxSignOutDialog> createState() =>
      _PendingOutboxSignOutDialogState();
}

class _PendingOutboxSignOutDialogState
    extends State<_PendingOutboxSignOutDialog> {
  bool _isBusy = false;
  String? _errorMessage;

  Future<void> _handleConfirm() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await widget.onDiscardAndSignOut();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorMessage = context.l10n.outboxCleanupFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppConfirmDialog(
      animation: widget.animation,
      title: l10n.outboxUnsyncedTitle,
      message: l10n.outboxSplashDiscardPrompt(widget.pendingCount),
      cancelLabel: l10n.commonCancel,
      confirmLabel: l10n.outboxDiscardAndSignOut(widget.pendingCount),
      isDestructive: true,
      isBusy: _isBusy,
      errorMessage: _errorMessage,
      onCancel: () => Navigator.of(context).pop(),
      onConfirm: _handleConfirm,
    );
  }
}
