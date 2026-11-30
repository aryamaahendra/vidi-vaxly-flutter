import 'package:flutter/material.dart';

import '../../core/theme/app_appearance.dart';
import '../../core/theme/app_visual_tokens.dart';

/// Deterministic initials avatar tinted from [AppVisualTokens.avatarTones].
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
    final radius = borderRadius ?? (tokens.isSoft ? size / 2 : 8.0);

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(radius),
        border: tokens.isSoft
            ? null
            : Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: tone.foreground,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.36,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
