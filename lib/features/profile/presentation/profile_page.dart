import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../core/auth/session_provider.dart';
import '../../../core/theme/appearance_provider.dart';
import '../../../shared/models/user.dart';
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
      return const FScaffold(
        childPad: false,
        child: Center(child: FCircularProgress()),
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileIdentityCard(user: user),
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
        FButton(
          variant: .destructive,
          size: .lg,
          prefix: const Icon(FLucideIcons.logOut, size: 18),
          onPress: () => ref.read(sessionProvider.notifier).logout(),
          child: const Text('Sign Out'),
        ),
        const SizedBox(height: 24),

        // Simple Dark / Light theme toggle
        const _ThemeToggleCard(),
      ],
    );

    return FScaffold(
      childPad: false,
      child: SafeArea(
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

class _ProfileIdentityCard extends StatelessWidget {
  const _ProfileIdentityCard({required this.user});

  final CurrentUser user;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    return AppSurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Row(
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
    final typography = context.theme.typography;

    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(
            appearance.isDark ? FLucideIcons.moon : FLucideIcons.sun,
            color: tokens.ink,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dark Mode',
                  style: AppTheme.displayTextStyle(context, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  appearance.isDark
                      ? 'Dark theme enabled'
                      : 'Light theme enabled',
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FSwitch(
            key: const Key('profile_theme_switch'),
            value: appearance.isDark,
            onChange: (_) =>
                ref.read(appearanceProvider.notifier).toggleTheme(),
          ),
        ],
      ),
    );
  }
}
