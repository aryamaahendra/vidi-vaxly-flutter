import 'package:flutter/material.dart';

import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_list_item.dart';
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
    final theme = Theme.of(context);
    final primaryGuardian = child.guardians.firstOrNull;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: InkWell(
        key: Key('child_card_${child.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          child.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          child.medicalRecordId,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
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
                  _infoItem(
                    theme,
                    Icons.cake_outlined,
                    '${_formatDate(child.dateOfBirth)} (${_formatAge(child.dateOfBirth)})',
                  ),
                  _infoItem(
                    theme,
                    child.sex == ChildSex.male ? Icons.male : Icons.female,
                    child.sex == ChildSex.male ? 'Male' : 'Female',
                  ),
                  _infoItem(
                    theme,
                    Icons.location_on_outlined,
                    child.wilayah.name,
                  ),
                  if (primaryGuardian != null)
                    _infoItem(
                      theme,
                      Icons.person_outline,
                      '${primaryGuardian.name} (${primaryGuardian.relationshipType.toWire().toLowerCase()})',
                    ),
                ],
              ),
              if (child.latestGrowthMeasurement != null ||
                  child.lastVisitDate != null) ...[
                const SizedBox(height: 10),
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    if (child.latestGrowthMeasurement != null)
                      Text(
                        'Growth: ${child.latestGrowthMeasurement!.weightKg.toStringAsFixed(1)} kg, ${child.latestGrowthMeasurement!.heightCm.toStringAsFixed(1)} cm',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (child.lastVisitDate != null)
                      Text(
                        'Last visit: ${_formatDate(child.lastVisitDate!)}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoItem(ThemeData theme, IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
