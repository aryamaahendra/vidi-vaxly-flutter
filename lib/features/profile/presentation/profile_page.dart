import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../app/theme.dart';
import '../../../core/auth/session_provider.dart';
import '../../../core/database/outbox_guard_service.dart';
import '../../../core/l10n/l10n_extensions.dart';
import '../../../core/l10n/localized_text.dart';
import '../../../core/sync/sync_engine.dart';
import '../../../core/sync/sync_state.dart';
import '../../../core/theme/appearance_provider.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../shared/l10n/enum_localizer.dart';
import '../../../shared/models/user.dart';
import '../../../shared/widgets/app_alert_banner.dart';
import '../../../shared/widgets/app_surface_card.dart';
import '../../../shared/widgets/content_constraint.dart';
import '../../../shared/widgets/initials_avatar.dart';
import '../../../shared/widgets/language_switcher.dart';
import 'widgets/facility_card.dart';

enum _PendingSignOutAction { cancel, syncFirst, discardAndSignOut }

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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            Text(
              l10n.profileAssignedFacilitiesTitle,
              style: AppTheme.displayTextStyle(context, fontSize: 16),
            ),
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
            prefix: const Icon(RemixIcons.logout_box_r_line, size: 16),
            onPress: _isSigningOut ? null : _handleSignOut,
            child: Text(l10n.commonSignOut),
          ),
        ),
      ],
    );

    return FScaffold(
      childPad: false,
      child: SafeArea(
        bottom: false,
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

      final action = await showFDialog<_PendingSignOutAction>(
        context: context,
        builder: (dialogContext, style, animation) => FDialog(
          animation: animation,
          builder: (dialogBodyContext, dialogStyle) {
            final maxHeight =
                MediaQuery.sizeOf(dialogBodyContext).height * 0.78;
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      dialogBodyContext.l10n.outboxUnsyncedTitle,
                      style: AppTheme.displayTextStyle(
                        dialogBodyContext,
                        fontSize: dialogBodyContext
                            .theme
                            .typography
                            .display
                            .xs
                            .fontSize,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dialogBodyContext.l10n.outboxProfileDiscardPrompt(
                        pendingCount,
                      ),
                      style: dialogBodyContext.theme.typography.body.sm
                          .copyWith(height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    FButton(
                      onPress: () =>
                          Navigator.of(dialogContext)
                              .pop(_PendingSignOutAction.syncFirst),
                      child: Flexible(
                        child: Text(
                          dialogBodyContext.l10n.outboxSyncFirst,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      variant: .destructive,
                      onPress: () =>
                          Navigator.of(dialogContext)
                              .pop(_PendingSignOutAction.discardAndSignOut),
                      child: Flexible(
                        child: Text(
                          dialogBodyContext.l10n.outboxDiscardAndSignOut(
                            pendingCount,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FButton(
                      variant: .outline,
                      onPress: () =>
                          Navigator.of(dialogContext)
                              .pop(_PendingSignOutAction.cancel),
                      child: Flexible(
                        child: Text(
                          dialogBodyContext.l10n.commonCancel,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

      if (!mounted ||
          action == null ||
          action == _PendingSignOutAction.cancel) {
        return;
      }

      if (action == _PendingSignOutAction.syncFirst) {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.profileSignOutSyncing),
        );
        await ref
            .read(syncEngineProvider.notifier)
            .syncNow(bypassBackoff: true);
        if (!mounted) return;
        final remaining = await guard.getPendingOutboxCount();
        if (!mounted) return;
        final syncState = ref.read(syncEngineProvider);
        if (remaining == 0 && syncState.status == SyncStatus.idle) {
          showFToast(
            context: context,
            title: LocalizedText((l10n) => l10n.profileSignOutSyncSuccess),
            icon: const Icon(RemixIcons.check_line),
          );
        } else {
          showFToast(
            context: context,
            title: LocalizedText((l10n) => l10n.profileSignOutSyncFailed),
            variant: .destructive,
          );
        }
        return;
      }

      if (action == _PendingSignOutAction.discardAndSignOut) {
        await guard.discardAndClearLocalData();
        if (!mounted) return;
        await ref.read(sessionProvider.notifier).logout();
      }
    } catch (_) {
      if (!mounted) return;
      showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.outboxCleanupFailed),
        variant: .destructive,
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
    final formattedRole = user.role.localizedLabel(context.l10n);
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    final facilitiesCell = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            context.l10n.profileFacilitiesCountLabel,
            style: typography.body.xs3.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$activeCount/${user.facilities.length}',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.sm.fontSize,
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
        ],
      ),
    );

    final roleCell = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            context.l10n.profileRoleLabel,
            style: typography.body.xs3.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            formattedRole,
            style: typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
        ],
      ),
    );

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: 18,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.email,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: typography.body.xs.fontSize,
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
          LayoutBuilder(
            builder: (context, constraints) {
              final stack = constraints.maxWidth < 360 || textScale >= 1.3;
              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    facilitiesCell,
                    Container(height: 1, color: tokens.divider),
                    roleCell,
                    Container(height: 1, color: tokens.divider),
                    const _ThemeGridCell(),
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: facilitiesCell),
                    Container(width: 1, color: tokens.divider),
                    Expanded(child: roleCell),
                    Container(width: 1, color: tokens.divider),
                    const Expanded(child: _ThemeGridCell()),
                  ],
                ),
              );
            },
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.profileThemeLabel,
                  style: typography.body.xs3.copyWith(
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
                        style: typography.body.xs.copyWith(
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
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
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
