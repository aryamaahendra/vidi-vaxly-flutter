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
    final size = context.theme.typography.body.lg.fontSize!;
    final heading = Text(
      title,
      style: AppTheme.displayTextStyle(context, fontSize: size, height: 1.25),
    );
    final action = FButton(
      key: buttonKey,
      size: .lg,
      variant: .ghost,
      mainAxisSize: .min,
      suffix: Icon(
        Directionality.of(context) == TextDirection.rtl
            ? RemixIcons.arrow_left_line
            : RemixIcons.arrow_right_line,
        size: 16,
        color: actionColor,
      ),
      onPress: onViewAll,
      child: Flexible(
        child: Text(
          context.l10n.commonViewAll,
          style: TextStyle(color: actionColor),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Leave room for the full translated title at large text sizes.
        if (constraints.maxWidth <
            MediaQuery.textScalerOf(context).scale(size) * 16) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading,
              Align(alignment: AlignmentDirectional.centerEnd, child: action),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: heading),
            const SizedBox(width: 8),
            action,
          ],
        );
      },
    );
  }
}
