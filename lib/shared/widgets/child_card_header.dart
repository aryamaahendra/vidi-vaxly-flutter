import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import 'initials_avatar.dart';
import 'status_badge.dart';

/// Keep the same identity and status layout in the roster and outreach lists.
class ChildCardHeader extends StatelessWidget {
  const ChildCardHeader({
    super.key,
    required this.id,
    required this.name,
    required this.recordLabel,
    this.status,
    this.compactIdentity = false,
  });

  final String id;
  final String name;
  final String recordLabel;
  final StatusBadge? status;
  final bool compactIdentity;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;
    final avatar = ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: InitialsAvatar(
          name: name,
          seed: id,
          size: 48,
          borderRadius: tokens.innerRadius,
        ),
      ),
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: AppTheme.displayTextStyle(context, fontSize: body.md.fontSize),
        ),
        if (!compactIdentity) const SizedBox(height: 4),
        Wrap(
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
    return Row(
      children: [
        avatar,
        const SizedBox(width: 12),
        Expanded(child: identity),
        if (!compactIdentity) ...[const SizedBox(width: 8), chevron],
      ],
    );
  }
}
