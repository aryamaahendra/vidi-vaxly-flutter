import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/providers/triage_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';

/// Quick-pick list displaying recently registered/visited children.
///
/// Staff can tap any child to immediately trigger a [triageLookupProvider] lookup
/// without typing or camera scanning.
class RecentChildrenQuickPick extends ConsumerWidget {
  const RecentChildrenQuickPick({super.key, required this.onSelectChild});

  final void Function(ChildListItem child) onSelectChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final recentChildrenAsync = ref.watch(recentChildrenProvider);

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Recent Children Quick-Pick',
                  style: AppTheme.displayTextStyle(context, fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap to triage recently accessed patient records without scanning',
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 12),
          recentChildrenAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => AppAlertBanner(
              tone: AppAlertTone.danger,
              message: 'Unable to load recent children: $error',
            ),
            data: (paginated) {
              if (paginated.items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      'No children registered yet.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                  ),
                );
              }

              return Column(
                children: paginated.items.map((child) {
                  return ListTile(
                    key: Key('quick_pick_child_${child.id}'),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    dense: true,
                    leading: InitialsAvatar(
                      name: child.name,
                      seed: child.medicalRecordId,
                      size: 36,
                    ),
                    title: Text(
                      child.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: child.medicalRecordId,
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize: 11,
                              color: tokens.inkMuted,
                            ),
                          ),
                          TextSpan(
                            text: ' • ${child.wilayah.name}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: tokens.inkMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    trailing: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: tokens.inkMuted,
                    ),
                    onTap: () => onSelectChild(child),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
