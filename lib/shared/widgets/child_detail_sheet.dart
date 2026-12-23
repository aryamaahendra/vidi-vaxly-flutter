import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import 'content_constraint.dart';

/// Action returned when the user taps a footer button in [showChildDetailSheet].
enum ChildDetailSheetAction { detail, visit }

/// Opens the Classic + Plush bottom sheet displaying a child summary with
/// sticky "Child Detail" (outline) and "Record Visit" (primary) actions.
Future<ChildDetailSheetAction?> showChildDetailSheet({
  required BuildContext context,
  required String title,
  required String childId,
  required Widget body,
  bool padBody = true,
}) {
  return showFSheet<ChildDetailSheetAction>(
    context: context,
    side: FLayout.btt,
    mainAxisMaxRatio: 0.9,
    useRootNavigator: true,
    builder: (context) => Container(
      decoration: BoxDecoration(
        color: context.visualTokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.visualTokens.modalRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: _ChildDetailSheetContent(
        title: title,
        childId: childId,
        body: body,
        padBody: padBody,
      ),
    ),
  );
}

class _ChildDetailSheetContent extends StatelessWidget {
  const _ChildDetailSheetContent({
    required this.title,
    required this.childId,
    required this.body,
    required this.padBody,
  });

  final String title;
  final String childId;
  final Widget body;
  final bool padBody;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final detail = FButton(
      key: Key('child_detail_$childId'),
      variant: .outline,
      size: .lg,
      onPress: () => navigator.pop(ChildDetailSheetAction.detail),
      child: Flexible(
        child: Text(l10n.overdueCardChildDetail, textAlign: TextAlign.center),
      ),
    );
    final visit = FButton(
      key: Key('record_visit_$childId'),
      variant: .primary,
      size: .lg,
      prefix: const Icon(RemixIcons.add_line, size: 18),
      onPress: () => navigator.pop(ChildDetailSheetAction.visit),
      child: Flexible(
        child: Text(l10n.childDetailVisit, textAlign: TextAlign.center),
      ),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Center(
          child: SizedBox(
            width: 40,
            child: FDivider(
              style: .delta(
                width: 4,
                color: context.visualTokens.divider,
                padding: .value(EdgeInsets.zero),
              ),
            ),
          ),
        ),
        ContentConstraint(
          padding: padBody ? EdgeInsets.zero : null,
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Text(
                title,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: context.theme.typography.body.lg.fontSize,
                ),
              ),
            ),
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: body,
          ),
        ),
        ContentConstraint(
          padding: padBody ? EdgeInsets.zero : null,
          child: SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: LayoutBuilder(
                builder: (context, box) {
                  if (box.maxWidth <
                      290 * MediaQuery.textScalerOf(context).scale(1)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [detail, visit],
                    );
                  }
                  return Row(
                    spacing: 10,
                    children: [
                      Expanded(child: detail),
                      Expanded(child: visit),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );

    return SafeArea(
      top: false,
      child: padBody ? ContentConstraint(child: content) : content,
    );
  }
}
