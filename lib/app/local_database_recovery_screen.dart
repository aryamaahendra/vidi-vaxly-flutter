import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../core/database/database_executor.dart';
import '../core/l10n/l10n_extensions.dart';
import '../shared/widgets/app_alert_banner.dart';
import '../shared/widgets/app_confirm_dialog.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/content_constraint.dart';
import 'theme.dart';

/// Root-level blocking recovery gate shown when the encrypted local database
/// cannot be opened due to Keystore errors, missing keys, or corruption.
///
/// Never wipes local data automatically; Staff must explicitly confirm before
/// resetting the database and losing unsynced Sync Outbox records.
class LocalDatabaseRecoveryScreen extends ConsumerStatefulWidget {
  const LocalDatabaseRecoveryScreen({super.key});

  @override
  ConsumerState<LocalDatabaseRecoveryScreen> createState() =>
      _LocalDatabaseRecoveryScreenState();
}

class _LocalDatabaseRecoveryScreenState
    extends ConsumerState<LocalDatabaseRecoveryScreen> {
  bool _isRetrying = false;
  bool _isResetting = false;
  String? _actionError;

  Future<void> _handleRetry() async {
    if (_isRetrying || _isResetting) return;
    setState(() {
      _isRetrying = true;
      _actionError = null;
    });
    try {
      final opened = await ref
          .read(databaseRecoveryProvider.notifier)
          .retryOpen();
      if (!mounted) return;
      if (!opened) {
        setState(() {
          _actionError = context.l10n.dbRecoveryRetryFailed;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _actionError = context.l10n.dbRecoveryRetryFailed;
      });
    } finally {
      if (mounted) {
        setState(() => _isRetrying = false);
      }
    }
  }

  Future<void> _handleResetPressed() async {
    if (_isRetrying || _isResetting) return;
    await showFDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext, style, animation) => _ConfirmDatabaseResetDialog(
        animation: animation,
        onConfirm: () async {
          setState(() {
            _isResetting = true;
            _actionError = null;
          });
          try {
            await ref
                .read(databaseRecoveryProvider.notifier)
                .resetLocalDatabase();
          } finally {
            if (mounted) {
              setState(() => _isResetting = false);
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final isBusy = _isRetrying || _isResetting;

    return FScaffold(
      key: const Key('local_db_recovery_screen'),
      childPad: false,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: ContentConstraint(
              maxWidth: 420,
              child: AppSurfaceCard(
                padding: const EdgeInsets.all(20),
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
                            RemixIcons.database_2_line,
                            size: 22,
                            color: tokens.crimson,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Semantics(
                      liveRegion: true,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.dbRecoveryTitle,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: typography.display.lg.fontSize,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            l10n.dbRecoveryBody,
                            style: typography.body.md.copyWith(
                              color: tokens.inkMuted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_actionError != null) ...[
                      const SizedBox(height: 16),
                      AppAlertBanner(
                        key: const Key('db_recovery_error_banner'),
                        message: _actionError!,
                        tone: AppAlertTone.danger,
                      ),
                    ],
                    const SizedBox(height: 24),
                    FButton(
                      key: const Key('db_recovery_retry_button'),
                      variant: .primary,
                      size: .lg,
                      onPress: isBusy ? null : _handleRetry,
                      prefix: _isRetrying
                          ? const FCircularProgress(size: .sm)
                          : const Icon(RemixIcons.refresh_line, size: 18),
                      child: Flexible(
                        child: Text(
                          l10n.commonRetry,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FButton(
                      key: const Key('db_recovery_reset_button'),
                      variant: .destructive,
                      size: .lg,
                      onPress: isBusy ? null : _handleResetPressed,
                      prefix: _isResetting
                          ? const FCircularProgress(size: .sm)
                          : const Icon(RemixIcons.delete_bin_line, size: 18),
                      child: Flexible(
                        child: Text(
                          l10n.dbRecoveryResetButton,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfirmDatabaseResetDialog extends StatefulWidget {
  const _ConfirmDatabaseResetDialog({
    required this.animation,
    required this.onConfirm,
  });

  final Animation<double> animation;
  final Future<void> Function() onConfirm;

  @override
  State<_ConfirmDatabaseResetDialog> createState() =>
      _ConfirmDatabaseResetDialogState();
}

class _ConfirmDatabaseResetDialogState
    extends State<_ConfirmDatabaseResetDialog> {
  bool _isBusy = false;
  String? _errorMessage;

  Future<void> _confirm() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await widget.onConfirm();
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _errorMessage = context.l10n.dbRecoveryResetFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppConfirmDialog(
      animation: widget.animation,
      title: l10n.dbRecoveryConfirmTitle,
      message: l10n.dbRecoveryConfirmBody,
      cancelLabel: l10n.commonCancel,
      confirmLabel: l10n.dbRecoveryConfirmAction,
      confirmKey: const Key('db_recovery_confirm_reset_button'),
      isDestructive: true,
      isBusy: _isBusy,
      errorMessage: _errorMessage,
      onCancel: () => Navigator.of(context).pop(),
      onConfirm: _confirm,
    );
  }
}
