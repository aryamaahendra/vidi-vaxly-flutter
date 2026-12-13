import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import '../models/child_guardian.dart';
import '../models/child_list_item.dart';
import '../models/immunization_status.dart';
import 'app_surface_card.dart';

/// Clinical Dossier card view for a single child in compact and medium widths.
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

  ChildOverallStatus? _parsedStatus() {
    final raw = child.immunizationStatus?.childOverallStatus;
    if (raw == null) return null;
    try {
      return ChildOverallStatus.fromString(raw);
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final clinicalColors = context.theme.extension<ClinicalStatusColors>();
    final primaryGuardian = child.guardians.firstOrNull;
    final status = _parsedStatus();

    final statusLabel = switch (status) {
      ChildOverallStatus.overdue => 'Overdue',
      ChildOverallStatus.completeForAge => 'Complete',
      ChildOverallStatus.upToDate => 'Up to Date',
      null => null,
    };

    final statusColor = switch (status) {
      ChildOverallStatus.overdue => clinicalColors.overdue,
      ChildOverallStatus.completeForAge => tokens.tealDeep,
      ChildOverallStatus.upToDate => tokens.inkMuted,
      null => tokens.inkMuted,
    };

    final series = child.immunizationStatus?.seriesCompletion;
    final dosesText = series != null
        ? '${series.completedSeries}/${series.totalSeries}'
        : '—';

    final weightText = child.latestGrowthMeasurement != null
        ? '${child.latestGrowthMeasurement!.weightKg} kg'
        : '—';

    final sexShort = child.sex == ChildSex.female ? 'F' : 'M';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('child_card_${child.id}'),
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top row: MRN in mono + status label
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    child.isProvisional
                        ? 'Provisional · Pending Sync'
                        : child.medicalRecordId,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: tokens.inkMuted,
                    ),
                  ),
                ),
                if (statusLabel != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    statusLabel,
                    style: typography.body.xs3.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),

            // Child name in display type + chevron
            Row(
              children: [
                Expanded(
                  child: Text(
                    child.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.displayTextStyle(context, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  FLucideIcons.chevronRight,
                  size: 16,
                  color: tokens.inkMuted,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3-column metric strip between hairline dividers
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                border: Border.symmetric(
                  horizontal: BorderSide(color: tokens.divider, width: 1),
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _MetricCell(
                        label: 'Age & Sex',
                        value: '${_formatAge(child.dateOfBirth)} · $sexShort',
                      ),
                    ),
                    _MetricDivider(color: tokens.divider),
                    Expanded(
                      child: _MetricCell(
                        label: 'Doses',
                        value: dosesText,
                        mono: true,
                      ),
                    ),
                    _MetricDivider(color: tokens.divider),
                    Expanded(
                      child: _MetricCell(
                        label: 'Weight',
                        value: weightText,
                        mono: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // Metadata row: Wilayah · Guardian on left, Last visit on right
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${child.wilayah.name} · ${primaryGuardian?.name ?? 'No guardian'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.xs3.copyWith(
                      fontSize: 11,
                      color: tokens.inkMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  child.lastVisitDate != null
                      ? _formatDate(child.lastVisitDate!)
                      : 'No visits',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 11,
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: color,
    );
  }
}

class _MetricCell extends StatelessWidget {
  const _MetricCell({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.body.xs3.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: mono
              ? AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                )
              : typography.body.xs2.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
        ),
      ],
    );
  }
}
