import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../core/theme/app_appearance.dart';
import '../../core/theme/app_visual_tokens.dart';

/// Deterministic initials avatar tinted from [AppVisualTokens.avatarTones] using Forui [FAvatar].
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar({
    super.key,
    required this.name,
    this.seed,
    this.size = 40,
    this.borderRadius,
  });

  final String name;
  final String? seed;
  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final initials = getInitials(name);
    final toneIndex = getAvatarToneIndex(seed ?? name);
    final tone = tokens.avatarTones[toneIndex % tokens.avatarTones.length];

    return FAvatar.raw(
      size: size,
      style: .delta(
        backgroundColor: tone.background,
        foregroundColor: tone.foreground,
      ),
      child: Center(
        child: Text(
          initials,
          style: context.theme.typography.body.xs.copyWith(
            color: tone.foreground,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.36,
            letterSpacing: 0.2,
          ),
        ),
      ),
    );
  }
}
