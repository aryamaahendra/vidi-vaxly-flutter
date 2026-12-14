import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/content_constraint.dart';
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
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState?.validate() ?? false) {
      final notifier = ref.read(authNotifierProvider.notifier);
      final success = await notifier.login(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted || success) return;

      final pending = notifier.pendingConflict;
      if (pending == null) return;

      final count = pending.conflict.pendingCount;
      await showFDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext, style, animation) => PopScope(
          canPop: false,
          child: FDialog(
            animation: animation,
            builder: (dialogBodyContext, style) => Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Unsynced Records From Another Account',
                    style: dialogBodyContext.theme.typography.body.lg,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Another Staff account has $count unsynced '
                    '${count == 1 ? 'record' : 'records'} in the Sync Outbox. '
                    'Sign in as the original user to sync them, or discard them to '
                    'continue as ${pending.user.email}.',
                    style: dialogBodyContext.theme.typography.body.sm,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FButton(
                        variant: .outline,
                        onPress: () async {
                          Navigator.of(dialogContext).pop();
                          await notifier.cancelCrossUserLogin();
                        },
                        child: const Text('Cancel'),
                      ),
                      FButton(
                        variant: .destructive,
                        onPress: () async {
                          Navigator.of(dialogContext).pop();
                          await notifier.confirmDiscardAndLogin();
                        },
                        child: Text('Discard $count & Continue'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(authNotifierProvider);
    final isWide = context.isExpandedUp;

    final errorMessage = loginState.hasError
        ? (loginState.error is AppException
              ? (loginState.error as AppException).message
              : loginState.error.toString())
        : null;

    final formContent = _LoginFormSection(
      formKey: _formKey,
      emailController: _emailController,
      passwordController: _passwordController,
      isLoading: loginState.isLoading,
      errorMessage: errorMessage,
      onSubmit: _handleLogin,
    );

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ContentConstraint(
              maxWidth: isWide ? 920 : 440,
              child: isWide
                  ? Row(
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
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _CompactEditorialHeader(),
                        const SizedBox(height: 20),
                        formContent,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Welcome back,\nClinician.',
          style: AppTheme.displayTextStyle(
            context,
            fontSize: typography.display.xl2.fontSize,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 14),
        Container(height: 1, color: tokens.divider),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: _DossierMetaItem(label: 'NETWORK', value: 'POSYANDU'),
              ),
              Expanded(
                child: _DossierMetaItem(label: 'ACCESS', value: 'STAFF ONLY'),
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

    return AppSurfaceCard(
      color: tokens.paperAlt,
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back,\nClinician.',
            style: AppTheme.displayTextStyle(
              context,
              fontSize: typography.display.xl2.fontSize,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Access assigned Posyandu caseloads, digital KMS growth records, and immunization schedules.',
            style: typography.body.sm.copyWith(
              color: tokens.inkMuted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Container(height: 1, color: tokens.divider),
          const SizedBox(height: 16),
          const _FeatureRow(
            icon: FLucideIcons.users,
            title: 'Catchment Caseloads',
            subtitle: 'Track due & overdue child immunizations.',
          ),
          const SizedBox(height: 12),
          const _FeatureRow(
            icon: FLucideIcons.activity,
            title: 'Digital KMS Charts',
            subtitle: 'Record visits, weights, and growth milestones.',
          ),
          const SizedBox(height: 12),
          const _FeatureRow(
            icon: FLucideIcons.qrCode,
            title: 'Instant QR Triage',
            subtitle: 'Scan child cards directly at the clinic desk.',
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

    return AppSurfaceCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Account Sign In',
            style: AppTheme.displayTextStyle(
              context,
              fontSize: typography.display.lg.fontSize,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Use your district-issued staff email and password.',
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
    required this.emailController,
    required this.passwordController,
    required this.isLoading,
    required this.errorMessage,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (errorMessage != null) ...[
            AppAlertBanner(message: errorMessage!, tone: AppAlertTone.danger),
            const SizedBox(height: 16),
          ],
          AppTextField(
            controller: emailController,
            label: 'Email Address',
            hint: 'kader@puskesmas.go.id',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(FLucideIcons.mail, size: 20),
            autofillHints: const [AutofillHints.email],
            validator: Validators.validateEmail,
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: passwordController,
            label: 'Password',
            hint: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(FLucideIcons.lock, size: 20),
            autofillHints: const [AutofillHints.password],
            validator: Validators.validatePassword,
          ),
          const SizedBox(height: 22),
          AppButton(text: 'Sign In', isLoading: isLoading, onPressed: onSubmit),
          if (AppConfig.useMockAuth) ...[
            const SizedBox(height: 16),
            const AppAlertBanner(
              tone: AppAlertTone.warning,
              icon: FLucideIcons.keyRound,
              title: 'Demo Mode Active',
              message: 'Mock authentication is enabled.\nDefault: kader.melati@vidi-vaxly.local',
            ),
          ],
          const SizedBox(height: 14),
          Text(
            'Authorized district & Posyandu personnel only.',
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
