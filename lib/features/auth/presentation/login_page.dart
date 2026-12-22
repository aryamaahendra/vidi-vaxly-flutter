import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../app/theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/error_localizer.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/content_constraint.dart';
import '../../../shared/widgets/language_switcher.dart';
import 'providers/auth_providers.dart';
import 'widgets/app_button.dart';
import 'widgets/app_text_field.dart';

/// Screen allowing clinical staff to sign in with email and password.
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  bool _submitted = false;
  bool _isSubmitting = false;
  final _formKey = GlobalKey<FormState>();
  final _errorBannerKey = GlobalKey();
  final _scrollController = ScrollController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  @override
  void dispose() {
    _scrollController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    super.dispose();
  }

  void _revealErrorBanner() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bannerContext = _errorBannerKey.currentContext;
      if (bannerContext != null) {
        Scrollable.ensureVisible(
          bannerContext,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          alignment: 0.1,
        );
      }
    });
  }

  Future<void> _handleLogin() async {
    if (_isSubmitting || ref.read(authNotifierProvider).isLoading) return;
    _submitted = true;
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    _isSubmitting = true;
    final notifier = ref.read(authNotifierProvider.notifier);
    final bool success;
    try {
      success = await notifier.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
    } finally {
      _isSubmitting = false;
    }
    if (!mounted || success) return;

    final pending = notifier.pendingConflict;
    if (pending == null) return;

    final count = pending.conflict.pendingCount;
    await showFDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext, style, animation) => _CrossUserConflictDialog(
        animation: animation,
        pendingCount: count,
        email: pending.user.email,
        onCancel: () async {
          await notifier.cancelCrossUserLogin();
        },
        onConfirmDiscard: () async {
          await notifier.confirmDiscardAndLogin();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Form fields cache errors, so refresh them once the new validators are built.
    ref.listen(localeProvider, (_, _) {
      if (!_submitted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _formKey.currentState?.validate();
      });
    });
    // Scroll newly surfaced sign-in errors into view for users at the password field.
    ref.listen<AsyncValue<void>>(authNotifierProvider, (prev, next) {
      if (next.hasError && prev?.error != next.error) {
        _revealErrorBanner();
      }
    });
    final loginState = ref.watch(authNotifierProvider);
    final isWide = context.isExpandedUp;

    final errorMessage = loginState.hasError
        ? localizeError(loginState.error!, context.l10n)
        : null;

    final formContent = _LoginFormSection(
      formKey: _formKey,
      errorBannerKey: _errorBannerKey,
      emailController: _emailController,
      passwordController: _passwordController,
      emailFocusNode: _emailFocusNode,
      passwordFocusNode: _passwordFocusNode,
      isLoading: loginState.isLoading,
      errorMessage: errorMessage,
      onSubmit: _handleLogin,
    );

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ContentConstraint(
              maxWidth: isWide ? 920 : 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: isWide
                        ? AlignmentDirectional.centerEnd
                        : Alignment.center,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      child: const LanguageSwitcher(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(flex: 5, child: _EditorialPanel()),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 5,
                          child: _EditorialFormCard(child: formContent),
                        ),
                      ],
                    )
                  else ...[
                    const _CompactEditorialHeader(),
                    const SizedBox(height: 20),
                    formContent,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactEditorialHeader extends StatelessWidget {
  const _CompactEditorialHeader();

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.loginWelcomeTitle,
          style: AppTheme.displayTextStyle(
            context,
            fontSize: typography.display.xl2.fontSize,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Container(height: 1, color: tokens.divider),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: _DossierMetaItem(
                  label: l10n.loginMetaNetworkLabel,
                  value: 'POSYANDU',
                ),
              ),
              Expanded(
                child: _DossierMetaItem(
                  label: l10n.loginMetaAccessLabel,
                  value: l10n.loginMetaAccessValue,
                ),
              ),
            ],
          ),
        ),
        Container(height: 1, color: tokens.divider),
      ],
    );
  }
}

class _EditorialPanel extends StatelessWidget {
  const _EditorialPanel();

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return AppSurfaceCard(
      color: tokens.paperAlt,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.loginWelcomeTitle,
            style: AppTheme.displayTextStyle(
              context,
              fontSize: typography.display.xl2.fontSize,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.loginEditorialSubtitle,
            style: typography.body.sm.copyWith(
              color: tokens.inkMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: tokens.divider),
          const SizedBox(height: 16),
          _FeatureRow(
            icon: RemixIcons.group_line,
            title: l10n.loginFeatureCaseloadsTitle,
            subtitle: l10n.loginFeatureCaseloadsSubtitle,
          ),
          const SizedBox(height: 12),
          _FeatureRow(
            icon: RemixIcons.heart_pulse_line,
            title: l10n.loginFeatureKmsTitle,
            subtitle: l10n.loginFeatureKmsSubtitle,
          ),
          const SizedBox(height: 12),
          _FeatureRow(
            icon: RemixIcons.qr_code_line,
            title: l10n.loginFeatureQrTitle,
            subtitle: l10n.loginFeatureQrSubtitle,
          ),
        ],
      ),
    );
  }
}

class _EditorialFormCard extends StatelessWidget {
  const _EditorialFormCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.loginFormTitle,
            style: AppTheme.displayTextStyle(
              context,
              fontSize: typography.display.lg.fontSize,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.loginFormSubtitle,
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _LoginFormSection extends StatelessWidget {
  const _LoginFormSection({
    required this.formKey,
    required this.errorBannerKey,
    required this.emailController,
    required this.passwordController,
    required this.emailFocusNode,
    required this.passwordFocusNode,
    required this.isLoading,
    required this.errorMessage,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final GlobalKey errorBannerKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final FocusNode emailFocusNode;
  final FocusNode passwordFocusNode;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null) ...[
            AppAlertBanner(
              key: errorBannerKey,
              message: errorMessage!,
              tone: AppAlertTone.danger,
            ),
            const SizedBox(height: 16),
          ],
          AppTextField(
            controller: emailController,
            focusNode: emailFocusNode,
            label: l10n.loginEmailLabel,
            hint: 'kader@puskesmas.go.id',
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => passwordFocusNode.requestFocus(),
            prefixIcon: const Icon(RemixIcons.mail_line, size: 20),
            autofillHints: const [AutofillHints.email],
            validator: (value) => Validators.validateEmail(value, l10n: l10n),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: passwordController,
            focusNode: passwordFocusNode,
            label: l10n.loginPasswordLabel,
            hint: '••••••••',
            obscureText: true,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => onSubmit(),
            prefixIcon: const Icon(RemixIcons.lock_line, size: 20),
            autofillHints: const [AutofillHints.password],
            validator: (value) =>
                Validators.validatePassword(value, l10n: l10n),
          ),
          const SizedBox(height: 22),
          AppButton(
            text: l10n.loginSignInButton,
            isLoading: isLoading,
            onPressed: onSubmit,
          ),
          if (AppConfig.useMockAuth) ...[
            const SizedBox(height: 16),
            AppAlertBanner(
              tone: AppAlertTone.warning,
              icon: RemixIcons.key_2_line,
              title: l10n.loginDemoModeTitle,
              message: l10n.loginDemoModeMessage,
            ),
          ],
          const SizedBox(height: 14),
          Text(
            l10n.loginAuthorizedOnly,
            textAlign: TextAlign.center,
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.xs2.fontSize,
              color: tokens.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DossierMetaItem extends StatelessWidget {
  const _DossierMetaItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTheme.monoTextStyle(
            context,
            fontSize: typography.body.xs2.fontSize,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.monoTextStyle(
            context,
            fontSize: typography.body.xs.fontSize,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ),
      ],
    );
  }
}

class _CrossUserConflictDialog extends StatefulWidget {
  const _CrossUserConflictDialog({
    required this.animation,
    required this.pendingCount,
    required this.email,
    required this.onCancel,
    required this.onConfirmDiscard,
  });

  final Animation<double> animation;
  final int pendingCount;
  final String email;
  final Future<void> Function() onCancel;
  final Future<void> Function() onConfirmDiscard;

  @override
  State<_CrossUserConflictDialog> createState() =>
      _CrossUserConflictDialogState();
}

class _CrossUserConflictDialogState extends State<_CrossUserConflictDialog> {
  bool _isBusy = false;
  String? _errorMessage;

  Future<void> _handleCancel() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await widget.onCancel();
    } finally {
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  Future<void> _handleConfirm() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await widget.onConfirmDiscard();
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
      title: l10n.loginCrossUserTitle,
      message: l10n.loginCrossUserMessage(widget.pendingCount, widget.email),
      cancelLabel: l10n.commonCancel,
      confirmLabel: l10n.loginCrossUserDiscardContinue(widget.pendingCount),
      isDestructive: true,
      isBusy: _isBusy,
      errorMessage: _errorMessage,
      onCancel: _handleCancel,
      onConfirm: _handleConfirm,
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(tokens.innerRadius),
            border: Border.all(color: tokens.borderColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, size: 16, color: tokens.tealDeep),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
