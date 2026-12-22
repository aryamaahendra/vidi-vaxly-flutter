import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';

class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    super.key,
    required this.title,
    required this.buttonKey,
    required this.onViewAll,
    this.actionColor,
  });

  final String title;
  final Key buttonKey;
  final VoidCallback onViewAll;
  final Color? actionColor;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final size = typography.body.md.fontSize!;
    final actionTextColor = actionColor ?? context.visualTokens.ink;
    final heading = Text(
      title,
      style: AppTheme.displayTextStyle(
        context,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
    );
    final action = FButton(
      key: buttonKey,
      variant: .ghost,
      mainAxisSize: .min,
      style: .delta(
        decoration: FVariants(const BoxDecoration(), variants: const {}),
        tappableStyle: .delta(motion: FTappableMotion.none),
        contentStyle: .delta(
          padding: .value(EdgeInsets.zero),
          constraints: const BoxConstraints(),
          spacing: 4,
        ),
      ),
      suffix: Icon(
        Directionality.of(context) == TextDirection.rtl
            ? RemixIcons.arrow_left_line
            : RemixIcons.arrow_right_line,
        size: 16,
        color: actionTextColor,
      ),
      onPress: onViewAll,
      child: Text(
        context.l10n.commonViewAll,
        style: typography.display.xs.copyWith(
          color: actionTextColor,
          fontWeight: FontWeight.w700,
          decoration: TextDecoration.underline,
          decorationColor: actionTextColor,
        ),
      ),
    );

    return Row(
      children: [
        Expanded(child: heading),
        const SizedBox(width: 12),
        action,
      ],
    );
  }
}
