import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Guardian section matching ChildDetailPage.tsx:
/// External "Guardians" heading followed by a divided surface card of linked guardians.
class GuardianCard extends StatelessWidget {
  const GuardianCard({super.key, required this.child});

  final ChildDetail child;

  void _copyPhone(BuildContext context, String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    showFToast(
      context: context,
      title: LocalizedText((l10n) => l10n.guardiansCopiedPhone(phone)),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final guardians = child.guardians;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.guardiansSectionTitle,
          style: AppTheme.displayTextStyle(
            context,
            fontSize: 16,
            color: tokens.ink,
          ),
        ),
        const SizedBox(height: 10),
        if (guardians.isEmpty)
          AppSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Text(
              l10n.guardiansEmpty,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
          )
        else
          AppSurfaceCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < guardians.length; i++) ...[
                  if (i > 0) Container(height: 1, color: tokens.divider),
                  _GuardianRow(
                    guardian: guardians[i],
                    relationshipLabel: guardians[i].relationshipType
                        .localizedLabel(l10n),
                    onCopyPhone: guardians[i].phone != null
                        ? () => _copyPhone(context, guardians[i].phone!)
                        : null,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _GuardianRow extends StatelessWidget {
  const _GuardianRow({
    required this.guardian,
    required this.relationshipLabel,
    this.onCopyPhone,
  });

  final ChildGuardian guardian;
  final String relationshipLabel;
  final VoidCallback? onCopyPhone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  guardian.name,
                  key: Key('guardian_name_${guardian.id}'),
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                relationshipLabel,
                style: typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
          if (guardian.nik != null && guardian.nik!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'NIK: ${guardian.nik}',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 11,
                color: tokens.inkMuted,
              ),
            ),
          ],
          if (guardian.phone != null &&
              guardian.phone!.isNotEmpty &&
              onCopyPhone != null) ...[
            const SizedBox(height: 2),
            FTappable(
              onPress: onCopyPhone,
              builder: (_, _, child) => child!,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 32),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      guardian.phone!,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(FLucideIcons.copy, size: 14, color: tokens.ink),
                  ],
                ),
              ),
            ),
          ],
          if (guardian.address != null && guardian.address!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              guardian.address!,
              style: typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
          ],
        ],
      ),
    );
  }
}
