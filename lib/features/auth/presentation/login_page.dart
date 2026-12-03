import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/brand_mark.dart';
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
      await ref
          .read(authNotifierProvider.notifier)
          .login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(authNotifierProvider);
    final theme = context.theme;

    final errorMessage = loginState.hasError
        ? (loginState.error is AppException
              ? (loginState.error as AppException).message
              : loginState.error.toString())
        : null;

    final formWidget = _LoginForm(
      formKey: _formKey,
      emailController: _emailController,
      passwordController: _passwordController,
      isLoading: loginState.isLoading,
      onSubmit: _handleLogin,
    );

    final formSection = context.isExpandedUp
        ? AppSurfaceCard(padding: const EdgeInsets.all(20), child: formWidget)
        : formWidget;

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: ContentConstraint(
              maxWidth: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _LoginHeader(),
                  const SizedBox(height: 18),
                  if (errorMessage != null) ...[
                    AppAlertBanner(
                      message: errorMessage,
                      tone: AppAlertTone.danger,
                    ),
                    const SizedBox(height: 16),
                  ],
                  formSection,
                  if (AppConfig.useMockAuth) ...[
                    const SizedBox(height: 16),
                    const AppAlertBanner(
                      tone: AppAlertTone.warning,
                      icon: FLucideIcons.keyRound,
                      title: 'Demo Mode Active',
                      message: 'Mock authentication is enabled.\nDefault: kader.melati@vidi-vaxly.local',
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Vidi-Vaxly Maternal & Child Immunization Network',
                    textAlign: TextAlign.center,
                    style: theme.typography.body.xs2.copyWith(
                      color: theme.colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader();

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final colors = theme.colors;
    final typography = theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const BrandMark(size: 38),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vidi-Vaxly Clinical',
                    style: typography.display.xl.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colors.foreground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Posyandu & Immunization Field App',
                    style: typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Sign in with your assigned clinic staff or district administrator account to access catchment caseloads and KMS records.',
          style: typography.body.xs.copyWith(
            color: colors.mutedForeground,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.isLoading,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool isLoading;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: emailController,
            label: 'Email Address',
            hint: 'kader@puskesmas.go.id',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(FLucideIcons.mail, size: 20),
            autofillHints: const [AutofillHints.email],
            validator: Validators.validateEmail,
          ),
          const SizedBox(height: 16),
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
        ],
      ),
    );
  }
}
