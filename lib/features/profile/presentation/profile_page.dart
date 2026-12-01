import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../core/auth/session_provider.dart';
import '../../../core/theme/appearance_provider.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/content_constraint.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/status_badge.dart';
import 'widgets/facility_card.dart';

/// Clinical Profile screen displaying user identity, role, account status,
/// appearance settings, assigned facilities, and a sign-out action.
class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final user = ref.watch(currentUserProvider);

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile'), centerTitle: false),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final identityContent = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        InitialsAvatar(name: user.name, seed: user.id, size: 56),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.name,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: 20,
                  color: tokens.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                user.email,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge.fromStatus(user.role.name),
                  StatusBadge.fromStatus(user.status.name),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final identityCard = AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: identityContent,
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        identityCard,
        const SizedBox(height: 20),

        // Assigned Facilities Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Assigned Facilities',
                overflow: TextOverflow.ellipsis,
                style: AppTheme.displayTextStyle(context, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${user.facilities.length} total',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                color: tokens.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        if (user.facilities.isEmpty)
          const AppAlertBanner(
            tone: AppAlertTone.warning,
            title: 'No Assigned Facilities',
            message: 'No facilities assigned yet. Please contact an administrator to assign a Posyandu or Puskesmas.',
          )
        else
          ...user.facilities.map(
            (facility) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: FacilityCard(facility: facility),
            ),
          ),

        const SizedBox(height: 12),

        // Danger Sign Out Button
        FilledButton.icon(
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Sign Out'),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.coralSoft,
            foregroundColor: tokens.crimson,
            side: BorderSide(
              color: tokens.borderStrong,
              width: tokens.borderWidth,
            ),
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => ref.read(sessionProvider.notifier).logout(),
        ),
        const SizedBox(height: 24),

        // Simple Dark / Light theme toggle
        const _ThemeToggleCard(),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), centerTitle: false),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Center(
            child: ContentConstraint(maxWidth: 640, child: content),
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleCard extends ConsumerWidget {
  const _ThemeToggleCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final tokens = context.visualTokens;
    final theme = Theme.of(context);

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      child: SwitchListTile(
        key: const Key('profile_theme_switch'),
        value: appearance.isDark,
        onChanged: (_) => ref.read(appearanceProvider.notifier).toggleTheme(),
        secondary: Icon(
          appearance.isDark
              ? Icons.dark_mode_outlined
              : Icons.wb_sunny_outlined,
          color: tokens.ink,
        ),
        title: Text(
          'Dark Mode',
          style: AppTheme.displayTextStyle(context, fontSize: 15),
        ),
        subtitle: Text(
          appearance.isDark ? 'Dark theme enabled' : 'Light theme enabled',
          style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
        ),
      ),
    );
  }
}
