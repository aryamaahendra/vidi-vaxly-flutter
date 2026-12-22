import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/providers/triage_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Quick-pick list displaying up to 5 recent children for instant triage lookup.
///
/// Matches the `Recent Children` section in `ScannerPage.tsx`.
class RecentChildrenQuickPick extends ConsumerWidget {
  const RecentChildrenQuickPick({super.key, required this.onSelectChild});

  final void Function(ChildListItem child) onSelectChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final recentChildrenAsync = ref.watch(recentChildrenProvider);

    return recentChildrenAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.homeRecentChildrenTitle,
            style: AppTheme.displayTextStyle(context, fontSize: 14),
          ),
          const SizedBox(height: 10),
          const AppSurfaceCard(
            padding: EdgeInsets.all(16),
            child: Center(child: FCircularProgress()),
          ),
        ],
      ),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            context.l10n.homeRecentChildrenTitle,
            style: AppTheme.displayTextStyle(context, fontSize: 14),
          ),
          const SizedBox(height: 10),
          AppAlertBanner(
            tone: AppAlertTone.danger,
            title: context.l10n.scanRecentChildrenLoadError,
            message: localizeError(error, context.l10n),
            action: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FButton(
                key: const Key('recent_children_retry_button'),
                variant: .outline,
                onPress: () => ref.invalidate(recentChildrenProvider),
                prefix: const Icon(RemixIcons.refresh_line, size: 16),
                child: Text(context.l10n.commonRetry),
              ),
            ),
          ),
        ],
      ),
      data: (paginated) {
        if (paginated.items.isEmpty) {
          return const SizedBox.shrink();
        }

        final items = paginated.items.take(5).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.homeRecentChildrenTitle,
              style: AppTheme.displayTextStyle(context, fontSize: 14),
            ),
            const SizedBox(height: 10),
            AppSurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) Container(height: 1, color: tokens.divider),
                    _RecentChildRow(
                      key: Key('quick_pick_child_${items[i].id}'),
                      child: items[i],
                      onTap: () => onSelectChild(items[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RecentChildRow extends StatelessWidget {
  const _RecentChildRow({super.key, required this.child, required this.onTap});

  final ChildListItem child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return FTappable(
      onPress: onTap,
      builder: (_, _, row) => row!,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      child.name,
                      style: theme.typography.body.xs.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${child.medicalRecordId} · ${child.wilayah.name}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 11,
                        color: tokens.inkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                RemixIcons.arrow_right_s_line,
                size: 16,
                color: tokens.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
