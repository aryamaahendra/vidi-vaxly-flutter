import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';

/// Card listing registered guardians for a child.
class GuardianCard extends StatelessWidget {
  const GuardianCard({super.key, required this.child});

  final ChildDetail child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final guardians = child.guardians;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(FLucideIcons.users, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Text(
                'Guardians (${guardians.length})',
                style: AppTheme.displayTextStyle(context, fontSize: 17),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (guardians.isEmpty)
            Text(
              'No guardians recorded for this child.',
              style: context.theme.typography.body.sm.copyWith(
                color: tokens.inkMuted,
              ),
            )
          else
            for (int i = 0; i < guardians.length; i++) ...[
              _buildGuardianRow(context, guardians[i]),
              if (i < guardians.length - 1) ...[
                const SizedBox(height: 8),
                const FDivider(),
                const SizedBox(height: 8),
              ],
            ],
        ],
      ),
    );
  }

  Widget _buildGuardianRow(BuildContext context, ChildGuardian guardian) {
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            InitialsAvatar(name: guardian.name, seed: guardian.id, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                guardian.name,
                key: Key('guardian_name_${guardian.id}'),
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.md.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: tokens.paperAlt,
                borderRadius: BorderRadius.circular(tokens.badgeRadius),
                border: Border.all(color: tokens.borderColor),
              ),
              child: Text(
                guardian.relationshipType.name.toUpperCase(),
                style: context.theme.typography.body.xs2.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.inkMuted,
                ),
              ),
            ),
          ],
        ),
        if (guardian.nik != null && guardian.nik!.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'NIK: ${guardian.nik}',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              color: tokens.inkMuted,
            ),
          ),
        ],
        if (guardian.phone != null && guardian.phone!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            'Phone: ${guardian.phone}',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 12,
              color: tokens.inkMuted,
            ),
          ),
        ],
        if (guardian.address != null && guardian.address!.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            'Address: ${guardian.address}',
            style: context.theme.typography.body.xs.copyWith(
              color: tokens.inkMuted,
            ),
          ),
        ],
      ],
    );
  }
}
