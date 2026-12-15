import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../app/theme.dart';
import '../../../core/auth/session_provider.dart';
import '../../../core/database/outbox_guard_service.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/theme/appearance_provider.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../shared/models/user.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/content_constraint.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/language_switcher.dart';
import 'widgets/facility_card.dart';

/// Clinical Profile screen displaying user identity dossier, theme toggle,
/// assigned facilities, and a sign-out action.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _isSigningOut = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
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
        const SizedBox(height: 16),

        // Language Section
        AppSurfaceCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.commonLanguage,
                style: typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: 10),
              const LanguageSwitcher(),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Assigned Facilities Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                l10n.profileAssignedFacilitiesTitle,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.displayTextStyle(context, fontSize: 16),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.profileFacilityUnitCount(user.facilities.length),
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
          AppAlertBanner(
            tone: AppAlertTone.warning,
            title: l10n.profileNoFacilitiesTitle,
            message: l10n.profileNoFacilitiesMessage,
          )
        else
          ...List.generate(user.facilities.length, (index) {
            final facility = user.facilities[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == user.facilities.length - 1 ? 0 : 10,
              ),
              child: FacilityCard(facility: facility),
            );
          }),

        const SizedBox(height: 28),

        // Sign Out Button
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: FButton(
            size: .lg,
            style: .delta(
              decoration: .delta([
                .all(
                  .value(
                    BoxDecoration(
                      color: tokens.coralSoft,
                      borderRadius: BorderRadius.circular(tokens.buttonRadius),
                      border: Border.all(
                        color: tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
                    ),
                  ),
                ),
              ]),
              contentStyle: .delta(
                padding: .value(
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                textStyle: .delta([
                  .all(
                    .value(
                      typography.body.sm.copyWith(
                        color: tokens.crimson,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ]),
                iconStyle: .delta([
                  .all(.value(IconThemeData(color: tokens.crimson, size: 16))),
                ]),
              ),
            ),
            prefix: const Icon(FLucideIcons.logOut, size: 16),
            onPress: _isSigningOut ? null : _handleSignOut,
            child: Text(l10n.commonSignOut),
          ),
        ),
      ],
    );

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            top: 16,
            bottom: context.floatingDockBottomPadding,
          ),
          child: Center(
            child: ContentConstraint(maxWidth: 640, child: content),
          ),
        ),
      ),
    );
  }

  Future<void> _handleSignOut() async {
    if (_isSigningOut) return;
    setState(() => _isSigningOut = true);

    try {
      final guard = ref.read(outboxGuardServiceProvider);
      final pendingCount = await guard.getPendingOutboxCount();
      if (!mounted) return;

      if (pendingCount == 0) {
        await guard.discardAndClearLocalData();
        if (!mounted) return;
        await ref.read(sessionProvider.notifier).logout();
        return;
      }

      await showFDialog<void>(
        context: context,
        builder: (dialogContext, style, animation) => FDialog(
          animation: animation,
          builder: (dialogBodyContext, style) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dialogBodyContext.l10n.outboxUnsyncedTitle,
                  style: dialogBodyContext.theme.typography.body.lg,
                ),
                const SizedBox(height: 8),
                Text(
                  dialogBodyContext.l10n.outboxProfileDiscardPrompt(
                    pendingCount,
                  ),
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
                        await ref.read(syncEngineProvider.notifier).syncNow();
                      },
                      child: Text(dialogBodyContext.l10n.outboxSyncFirst),
                    ),
                    FButton(
                      variant: .destructive,
                      onPress: () async {
                        Navigator.of(dialogContext).pop();
                        await guard.discardAndClearLocalData();
                        if (!mounted) return;
                        await ref.read(sessionProvider.notifier).logout();
                      },
                      child: Text(
                        dialogBodyContext.l10n.outboxDiscardAndSignOut(
                          pendingCount,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }
}

class _ProfileIdentityCard extends StatelessWidget {
  const _ProfileIdentityCard({required this.user});

  final CurrentUser user;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final activeCount = user.facilities.where((f) => f.active).length;
    final roleName = user.role.name;
    final formattedRole = roleName.isEmpty
        ? roleName
        : '${roleName[0].toUpperCase()}${roleName.substring(1)}';

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                InitialsAvatar(
                  name: user.name,
                  seed: user.id,
                  size: 56,
                  borderRadius: tokens.inputRadius,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: 18,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 12,
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: tokens.divider),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          context.l10n.profileFacilitiesCountLabel,
                          style: typography.body.xs3.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: tokens.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$activeCount/${user.facilities.length}',
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, color: tokens.divider),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          context.l10n.profileRoleLabel,
                          style: typography.body.xs3.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: tokens.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formattedRole,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(width: 1, color: tokens.divider),
                const Expanded(child: _ThemeGridCell()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeGridCell extends ConsumerWidget {
  const _ThemeGridCell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final isDark = appearance.isDark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final l10n = context.l10n;
    final semanticLabel = isDark
        ? l10n.profileSwitchToLightTheme
        : l10n.profileSwitchToDarkTheme;

    return Semantics(
      button: true,
      toggled: isDark,
      label: semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: FTappable(
          key: const Key('profile_theme_switch'),
          onPress: () => ref.read(appearanceProvider.notifier).toggleTheme(),
          builder: (_, states, child) {
            final isPressed = states.contains(FTappableVariant.pressed);
            return ColoredBox(
              color: isPressed ? tokens.paperAlt : const Color(0x00000000),
              child: child,
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.profileThemeLabel,
                  style: typography.body.xs3.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: tokens.inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        appearance.themeMeta.shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.xs.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ExcludeSemantics(
                      child: Container(
                        width: 28,
                        height: 16,
                        padding: const EdgeInsets.all(1),
                        decoration: BoxDecoration(
                          color: isDark ? tokens.tealDeep : tokens.paperAlt,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isDark
                                ? tokens.tealDeep
                                : tokens.borderColor,
                            width: 1,
                          ),
                        ),
                        child: AnimatedAlign(
                          duration: disableAnimations
                              ? Duration.zero
                              : const Duration(milliseconds: 150),
                          alignment: isDark
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: isDark ? tokens.onPrimary : tokens.surface,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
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
