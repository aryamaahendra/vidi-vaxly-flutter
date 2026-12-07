import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/responsive_builder.dart';

/// Visit summary card and responsive Commit / Save Draft action bar.
class VisitSummaryFooter extends StatelessWidget {
  const VisitSummaryFooter({
    super.key,
    required this.doseCount,
    required this.growthEnabled,
    required this.kipiCount,
    required this.disabled,
    required this.onCommit,
    required this.onSaveDraft,
  });

  final int doseCount;
  final bool growthEnabled;
  final int kipiCount;
  final bool disabled;
  final VoidCallback onCommit;
  final VoidCallback onSaveDraft;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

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
      prefix: const Icon(FLucideIcons.circleCheck),
      child: const Flexible(
        child: Text(
          'Save & Commit Visit',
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
      prefix: const Icon(FLucideIcons.fileText),
      child: const Flexible(
        child: Text(
          'Save as Draft',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      color: tokens.paperAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'VISIT SUMMARY',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.xs3.fontSize,
              fontWeight: FontWeight.w700,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$doseCount dose${doseCount == 1 ? '' : 's'} · '
            'Growth ${growthEnabled ? 'included' : 'off'} · '
            '$kipiCount KIPI',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.sm.fontSize,
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 14),
          ResponsiveBuilder(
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
          ),
        ],
      ),
    );
  }
}
