import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Card view for a single child in compact and medium window widths.
class ChildCard extends StatelessWidget {
  const ChildCard({super.key, required this.child, required this.onTap});

  final ChildListItem child;
  final VoidCallback onTap;

  String _formatAge(DateTime dob) {
    final now = DateTime.now();
    int months = (now.year - dob.year) * 12 + now.month - dob.month;
    if (now.day < dob.day) months--;
    if (months < 0) months = 0;

    final years = months ~/ 12;
    final remainingMonths = months % 12;

    if (years == 0) {
      return '$remainingMonths mo';
    } else if (remainingMonths == 0) {
      return '$years yr';
    } else {
      return '$years yr $remainingMonths mo';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final primaryGuardian = child.guardians.firstOrNull;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: AppSurfaceCard(
        key: Key('child_card_${child.id}'),
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(
                  name: child.name,
                  seed: child.medicalRecordId,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        style: AppTheme.displayTextStyle(context, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        child.medicalRecordId,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (child.immunizationStatus != null)
                  StatusBadge.fromStatus(
                    child.immunizationStatus!.childOverallStatus,
                    compact: true,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _ChildInfoItem(
                  icon: FLucideIcons.cake,
                  text:
                      '${_formatDate(child.dateOfBirth)} (${_formatAge(child.dateOfBirth)})',
                ),
                _ChildInfoItem(
                  icon: FLucideIcons.user,
                  text: child.sex == ChildSex.male ? 'Male' : 'Female',
                ),
                _ChildInfoItem(
                  icon: FLucideIcons.mapPin,
                  text: child.wilayah.name,
                ),
                if (primaryGuardian != null)
                  _ChildInfoItem(
                    icon: FLucideIcons.users,
                    text:
                        '${primaryGuardian.name} (${primaryGuardian.relationshipType.toWire().toLowerCase()})',
                  ),
              ],
            ),
            if (child.latestGrowthMeasurement != null ||
                child.lastVisitDate != null) ...[
              const SizedBox(height: 10),
              const FDivider(),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (child.latestGrowthMeasurement != null)
                    Text(
                      'Growth: ${child.latestGrowthMeasurement!.weightKg.toStringAsFixed(1)} kg, ${child.latestGrowthMeasurement!.heightCm.toStringAsFixed(1)} cm',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 11,
                        color: tokens.inkMuted,
                      ),
                    ),
                  if (child.lastVisitDate != null)
                    Text(
                      'Last visit: ${_formatDate(child.lastVisitDate!)}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 11,
                        color: tokens.inkMuted,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChildInfoItem extends StatelessWidget {
  const _ChildInfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: tokens.inkMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: typography.body.xs2.copyWith(color: tokens.inkMuted),
          ),
        ),
      ],
    );
  }
}
