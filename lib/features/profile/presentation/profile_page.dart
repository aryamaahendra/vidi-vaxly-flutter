import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/breakpoints.dart';
import '../../../shared/widgets/content_constraint.dart';
import '../../auth/presentation/auth_providers.dart';

/// Placeholder profile screen with user details and a logout button.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final theme = Theme.of(context);

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: CircleAvatar(
            radius: 48,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(
              Icons.person_rounded,
              size: 56,
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'User Profile',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'user@example.com',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 32),
        Card(
          elevation: 0,
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.5,
          ),
          child: const Column(
            children: [
              ListTile(
                leading: Icon(Icons.badge_outlined),
                title: Text('Account ID'),
                subtitle: Text('usr_92837482'),
              ),
              Divider(height: 1),
              ListTile(
                leading: Icon(Icons.security_outlined),
                title: Text('Session'),
                subtitle: Text('Active (Mock JWT stored)'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Log Out'),
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.errorContainer,
            foregroundColor: theme.colorScheme.onErrorContainer,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: authState.isLoading
              ? null
              : () => ref.read(authNotifierProvider.notifier).logout(),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), centerTitle: true),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: ContentConstraint(
              maxWidth: 500,
              child: context.isExpandedUp
                  ? Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: content,
                      ),
                    )
                  : content,
            ),
          ),
        ),
      ),
    );
  }
}
