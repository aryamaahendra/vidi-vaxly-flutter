import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';

/// Deterministic initials avatar tinted from [AppVisualTokens.avatarTones].
///
/// Renders as a Forui [FAvatar] circle by default, or as a rounded-square
/// Classic + Plush box when [borderRadius] is provided.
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

    if (borderRadius != null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(borderRadius!),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          initials,
          style: AppTheme.displayTextStyle(
            context,
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            color: tone.foreground,
            letterSpacing: 0.2,
          ),
        ),
      );
    }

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
