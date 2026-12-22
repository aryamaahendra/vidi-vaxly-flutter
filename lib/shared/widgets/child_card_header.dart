import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import 'initials_avatar.dart';
import 'status_badge.dart';

enum ChildCardLayout { mosaic, trail, ticket, portrait }

/// Keep the same identity and status layout in the roster and outreach lists.
class ChildCardHeader extends StatelessWidget {
  const ChildCardHeader({
    super.key,
    required this.id,
    required this.name,
    required this.recordLabel,
    this.status,
    this.compactIdentity = false,
    this.layout,
    this.demographics,
  });

  final String id;
  final String name;
  final String recordLabel;
  final StatusBadge? status;
  final bool compactIdentity;
  final ChildCardLayout? layout;
  final String? demographics;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;
    final profile = layout == ChildCardLayout.portrait;
    final avatar = ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: InitialsAvatar(
          name: name,
          seed: id,
          size: profile ? 68 : 48,
          borderRadius: profile || layout == ChildCardLayout.trail
              ? null
              : tokens.innerRadius,
        ),
      ),
    );
    final identity = Column(
      crossAxisAlignment: profile
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Text(
          name,
          textAlign: profile ? TextAlign.center : TextAlign.start,
          style: AppTheme.displayTextStyle(
            context,
            fontSize: layout == null ? body.md.fontSize : body.lg.fontSize,
          ),
        ),
        if (demographics != null)
          Text(demographics!, style: body.sm.copyWith(color: tokens.inkMuted)),
        if (!compactIdentity) const SizedBox(height: 4),
        if (layout != ChildCardLayout.ticket)
          Wrap(
            alignment: profile ? WrapAlignment.center : WrapAlignment.start,
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                recordLabel,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: body.xs.fontSize,
                  color: tokens.inkMuted,
                ),
              ),
              ?status,
            ],
          ),
      ],
    );
    final chevron = Icon(
      Directionality.of(context) == TextDirection.rtl
          ? RemixIcons.arrow_left_s_line
          : RemixIcons.arrow_right_s_line,
      size: 20,
      color: tokens.inkMuted,
    );
    if (profile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 38,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(tokens.innerRadius),
                    gradient: LinearGradient(
                      colors: [tokens.heroFrom, tokens.heroTo],
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: tokens.surface,
                ),
                child: Padding(padding: const EdgeInsets.all(4), child: avatar),
              ),
              PositionedDirectional(
                end: 8,
                top: 9,
                child: Icon(
                  RemixIcons.arrow_right_s_line,
                  size: 20,
                  color: tokens.heroText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          identity,
        ],
      );
    }

    final row = Row(
      children: [
        avatar,
        const SizedBox(width: 12),
        Expanded(child: identity),
        if (!compactIdentity) ...[const SizedBox(width: 8), chevron],
      ],
    );
    if (layout != ChildCardLayout.ticket) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: tokens.heroFrom,
            borderRadius: BorderRadius.circular(tokens.innerRadius),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  recordLabel,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: body.sm.fontSize,
                    color: tokens.heroText,
                  ),
                ),
                if (status != null)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tokens.surface,
                      borderRadius: BorderRadius.circular(tokens.badgeRadius),
                    ),
                    child: status!,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        row,
      ],
    );
  }
}
