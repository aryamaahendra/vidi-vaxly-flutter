import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/initials_avatar.dart';

/// Inline user avatar header for [HomePage], replacing the old AppBar and page title.
///
/// Displays the user's [InitialsAvatar], a compact greeting (`Hi, <Name>`),
/// role & facility summary (`Staff · <Facility>` or `<N> Facilities`), and a
/// refresh button. Tapping the avatar/user info navigates to `/profile`.
class HomeUserHeader extends StatelessWidget {
  const HomeUserHeader({
    super.key,
    required this.user,
    required this.onRefresh,
    required this.onProfileTap,
  });

  final CurrentUser? user;
  final VoidCallback onRefresh;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final info = _UserHeaderInfo.fromUser(user);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: InkWell(
            key: const Key('home_user_header_profile_tap'),
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Row(
                children: [
                  InitialsAvatar(
                    name: info.name,
                    seed: info.seed,
                    size: 42,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hi, ${info.name}',
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 15,
                            color: tokens.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${info.roleLabel} · ${info.facilityLabel}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: tokens.inkMuted,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          key: const Key('dashboard_refresh_button'),
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Refresh Dashboard',
          onPressed: onRefresh,
          style: IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: tokens.paperAlt,
            foregroundColor: tokens.ink,
            side: BorderSide(
              color: tokens.borderColor,
              width: tokens.borderWidth,
            ),
          ),
        ),
      ],
    );
  }
}

class _UserHeaderInfo {
  const _UserHeaderInfo({
    required this.name,
    required this.seed,
    required this.roleLabel,
    required this.facilityLabel,
  });

  factory _UserHeaderInfo.fromUser(CurrentUser? user) {
    if (user == null) {
      return const _UserHeaderInfo(
        name: 'Field Staff',
        seed: 'guest',
        roleLabel: 'Staff',
        facilityLabel: 'No facility assigned',
      );
    }

    final roleLabel = switch (user.role) {
      UserRole.admin => 'Admin',
      UserRole.staff => 'Staff',
      UserRole.guardian => 'Guardian',
    };

    final facilityLabel = switch (user.facilities.length) {
      0 => 'No facility assigned',
      1 => user.facilities.first.name,
      final count => '$count Facilities',
    };

    return _UserHeaderInfo(
      name: user.name,
      seed: user.id,
      roleLabel: roleLabel,
      facilityLabel: facilityLabel,
    );
  }

  final String name;
  final String seed;
  final String roleLabel;
  final String facilityLabel;
}
