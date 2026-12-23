import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import 'status_badge.dart';

/// Two-column field row used in summary cards and detail bottom sheets.
class ChildSummaryPair extends StatelessWidget {
  const ChildSummaryPair(this.left, this.right, {super.key});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Expanded(child: left),
        Expanded(child: right),
      ],
    );
  }
}

/// Labeled value (or [StatusBadge]) used in summary cards and detail sheets.
class ChildSummaryField extends StatelessWidget {
  const ChildSummaryField(
    this.label,
    this.value, {
    super.key,
    this.numeric = false,
    this.badge,
  });

  final String label;
  final String value;
  final bool numeric;
  final StatusBadge? badge;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(label, style: body.xs.copyWith(color: tokens.inkMuted)),
        badge ??
            Text(
              value,
              style: numeric
                  ? AppTheme.monoTextStyle(
                      context,
                      fontSize: body.sm.fontSize,
                      color: tokens.ink,
                      fontWeight: FontWeight.w600,
                    )
                  : body.sm.copyWith(fontWeight: FontWeight.w600),
            ),
      ],
    );
  }
}
