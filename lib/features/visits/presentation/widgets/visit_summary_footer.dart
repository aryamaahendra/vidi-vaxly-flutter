import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/responsive_builder.dart';

/// Responsive Commit / Save Draft action bar for the visit form.
class VisitSummaryFooter extends StatelessWidget {
  const VisitSummaryFooter({
    super.key,
    required this.disabled,
    required this.onCommit,
    required this.onSaveDraft,
  });

  final bool disabled;
  final VoidCallback onCommit;
  final VoidCallback onSaveDraft;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;

    final commitButton = FButton(
      key: const Key('save_and_commit_button'),
      size: .lg,
      style: .delta(
        decoration: .delta([
          .all(
            .value(
              BoxDecoration(
                color: context.theme.colors.primary,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
            ),
          ),
        ]),
      ),
      onPress: disabled ? null : onCommit,
      prefix: const Icon(RemixIcons.checkbox_circle_line),
      child: Flexible(
        child: Text(
          context.l10n.visitSaveAndCommitButton,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    final draftButton = FButton(
      key: const Key('save_draft_button'),
      variant: .outline,
      size: .lg,
      onPress: disabled ? null : onSaveDraft,
      prefix: const Icon(RemixIcons.file_text_line),
      child: Flexible(
        child: Text(
          context.l10n.visitSaveAsDraftButton,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    return ResponsiveBuilder(
      compact: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [commitButton, const SizedBox(height: 10), draftButton],
      ),
      medium: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(child: draftButton),
          const SizedBox(width: 12),
          Flexible(child: commitButton),
        ],
      ),
    );
  }
}
