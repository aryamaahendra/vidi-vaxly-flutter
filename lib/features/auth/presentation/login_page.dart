import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/config/app_config.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../core/utils/validators.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_hero_card.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/appearance_switcher.dart';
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
    final theme = Theme.of(context);
    final tokens = context.visualTokens;

    final errorMessage = loginState.hasError
        ? (loginState.error is AppException
              ? (loginState.error as AppException).message
              : loginState.error.toString())
        : null;

    final headerWidget = tokens.isSoft
        ? AppHeroCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const BrandMark(size: 36),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vidi-Vaxly Clinical',
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: 22,
                              color: tokens.heroText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Posyandu & Immunization Field App',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.heroMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const CompactAppearanceButton(iconOnly: true),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Sign in with your assigned clinic staff or district administrator account to access catchment caseloads and KMS records.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.heroMuted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          )
        : Column(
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
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Posyandu & Immunization Field App',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const CompactAppearanceButton(iconOnly: true),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Sign in with your assigned clinic staff or district administrator account to access catchment caseloads and KMS records.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.inkMuted,
                  height: 1.45,
                ),
              ),
            ],
          );

    final formFields = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'kader@puskesmas.go.id',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined, size: 20),
            autofillHints: const [AutofillHints.email],
            validator: Validators.validateEmail,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _passwordController,
            label: 'Password',
            hint: '••••••••',
            obscureText: true,
            prefixIcon: const Icon(Icons.lock_outline, size: 20),
            autofillHints: const [AutofillHints.password],
            validator: Validators.validatePassword,
          ),
          const SizedBox(height: 22),
          AppButton(
            text: 'Sign In',
            isLoading: loginState.isLoading,
            onPressed: _handleLogin,
          ),
        ],
      ),
    );

    final formSection = (tokens.isSoft || context.isExpandedUp)
        ? AppSurfaceCard(padding: const EdgeInsets.all(20), child: formFields)
        : formFields;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: ContentConstraint(
              maxWidth: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  headerWidget,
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
                    AppAlertBanner(
                      tone: AppAlertTone.warning,
                      icon: Icons.vpn_key_outlined,
                      title: 'Demo Mode Active',
                      message: 'Mock authentication is enabled.\nDefault: kader.melati@vidi-vaxly.local',
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Vidi-Vaxly Maternal & Child Immunization Network',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.inkMuted,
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
