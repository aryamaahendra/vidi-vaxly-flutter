import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';

/// Immediate error UI with Retry button when dashboard aggregation fails.
class DashboardErrorView extends StatelessWidget {
  const DashboardErrorView({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Semantics(
      liveRegion: true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: ContentConstraint(
            maxWidth: 460,
            child: AppSurfaceCard(
              borderColor: tokens.dangerBorder,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FBadge(
                      variant: .destructive,
                      style: .delta(
                        padding: .value(
                          const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                        ),
                        decoration: .value(
                          BoxDecoration(
                            color: tokens.coralSoft,
                            borderRadius: BorderRadius.circular(
                              tokens.badgeRadius,
                            ),
                            border: Border.all(
                              color: tokens.borderColor,
                              width: tokens.borderWidth,
                            ),
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              RemixIcons.alert_line,
                              size: 16,
                              color: tokens.crimson,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.homeSyncErrorBadge,
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize: typography.body.xs2.fontSize,
                              fontWeight: FontWeight.w700,
                              color: tokens.crimson,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.homeErrorTitle,
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: typography.body.md.fontSize,
                      color: tokens.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FDivider(
                    style: .delta(
                      color: tokens.divider,
                      width: 1,
                      padding: .value(EdgeInsets.zero),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    localizeError(error, l10n),
                    style: typography.body.sm.copyWith(
                      color: tokens.ink,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      Text(
                        l10n.homeErrorHint,
                        style: typography.body.xs.copyWith(
                          color: tokens.inkMuted,
                          height: 1.4,
                        ),
                      ),
                      FButton(
                        key: const Key('dashboard_retry_button'),
                        prefix: const Icon(RemixIcons.refresh_line, size: 18),
                        onPress: onRetry,
                        child: Text(l10n.commonRetry),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
