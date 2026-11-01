import 'package:flutter/material.dart';

import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Table-like row view for expanded (desktop/tablet landscape) layouts.
class ChildTableRow extends StatelessWidget {
  const ChildTableRow({super.key, required this.child, required this.onTap});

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

    return InkWell(
      key: Key('child_row_${child.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Row(
          children: [
            // Name & MRID
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    child.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    child.medicalRecordId,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ),
            // DOB & Age
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatDate(child.dateOfBirth),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    _formatAge(child.dateOfBirth),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            // Sex
            SizedBox(
              width: 70,
              child: Text(
                child.sex == ChildSex.male ? 'Male' : 'Female',
                style: theme.textTheme.bodySmall,
              ),
            ),
            // Wilayah
            Expanded(
              flex: 2,
              child: Text(
                child.wilayah.name,
                style: theme.textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Guardian
            Expanded(
              flex: 2,
              child: Text(
                primaryGuardian != null
                    ? '${primaryGuardian.name} (${primaryGuardian.relationshipType.toWire().toLowerCase()})'
                    : '-',
                style: theme.textTheme.bodySmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Growth / Last Visit
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (child.latestGrowthMeasurement != null)
                    Text(
                      '${child.latestGrowthMeasurement!.weightKg.toStringAsFixed(1)} kg / ${child.latestGrowthMeasurement!.heightCm.toStringAsFixed(1)} cm',
                      style: theme.textTheme.labelSmall,
                    ),
                  if (child.lastVisitDate != null)
                    Text(
                      'Visit: ${_formatDate(child.lastVisitDate!)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (child.latestGrowthMeasurement == null &&
                      child.lastVisitDate == null)
                    Text('-', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            // Status Badge
            SizedBox(
              width: 155,
              child: child.immunizationStatus != null
                  ? StatusBadge.fromStatus(
                      child.immunizationStatus!.childOverallStatus,
                      compact: true,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
