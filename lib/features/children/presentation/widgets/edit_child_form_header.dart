import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';

/// Header row for the Edit Child screen with a 48×48 back button and wrapping
/// display title / mono MRID subtitle.
class EditChildFormHeader extends StatelessWidget {
  const EditChildFormHeader({
    super.key,
    required this.title,
    this.subtitle,
    required this.onBack,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: true,
          label: context.l10n.childFormCancelGoBack,
          child: FTappable(
            onPress: onBack,
            builder: (_, _, child) => child!,
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              alignment: Alignment.center,
              child: Icon(
                RemixIcons.arrow_left_line,
                size: 20,
                color: tokens.ink,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: typography.display.xs.fontSize,
                    color: tokens.ink,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: typography.body.xs.fontSize,
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
