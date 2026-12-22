import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../utils/clinical_formatters.dart';
import '../l10n/enum_localizer.dart';
import '../models/child_list_item.dart';
import '../models/immunization_status.dart';
import 'app_surface_card.dart';

/// Clinical Dossier card view for a single child in compact and medium widths.
class ChildCard extends StatelessWidget {
  const ChildCard({super.key, required this.child, required this.onTap});

  final ChildListItem child;
  final VoidCallback onTap;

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
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final clinicalColors = context.theme.extension<ClinicalStatusColors>();
    final primaryGuardian = child.guardians.firstOrNull;
    final status = _parsedStatus();

    final statusLabel = status?.localizedShortLabel(l10n);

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
        ? formatWeightKg(child.latestGrowthMeasurement!.weightKg)
        : '—';

    final sexShort = child.sex.localizedShortLabel(l10n);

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
                        ? l10n.childCardProvisionalSync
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.displayTextStyle(context, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  RemixIcons.arrow_right_s_line,
                  size: 16,
                  color: tokens.inkMuted,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 3-column metric strip between hairline dividers (reflows when narrow/scaled)
            FDivider(
              style: .delta(
                color: tokens.divider,
                width: 1,
                padding: .value(EdgeInsets.zero),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final textScale =
                      MediaQuery.textScalerOf(context).scale(14) / 14;
                  final compactMetrics =
                      constraints.maxWidth < 290 || textScale >= 1.35;
                  final ageCell = _MetricCell(
                    label: l10n.childCardAgeAndSex,
                    value:
                        '${formatChildAge(child.dateOfBirth, l10n: l10n)} · $sexShort',
                  );
                  final seriesCell = _MetricCell(
                    label: l10n.childCardSeries,
                    value: dosesText,
                    mono: true,
                  );
                  final weightCell = _MetricCell(
                    label: l10n.childCardWeight,
                    value: weightText,
                    mono: true,
                  );

                  if (compactMetrics) {
                    return Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: [ageCell, seriesCell, weightCell],
                    );
                  }

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: ageCell),
                        _MetricDivider(color: tokens.divider),
                        Expanded(child: seriesCell),
                        _MetricDivider(color: tokens.divider),
                        Expanded(child: weightCell),
                      ],
                    ),
                  );
                },
              ),
            ),
            FDivider(
              style: .delta(
                color: tokens.divider,
                width: 1,
                padding: .value(EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 8),

            // Metadata row: Wilayah · Guardian on left, Last visit on right (stacks when narrow)
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale =
                    MediaQuery.textScalerOf(context).scale(14) / 14;
                final stackMeta =
                    constraints.maxWidth < 280 || textScale >= 1.35;
                final originText = Text(
                  '${child.wilayah.name} · ${primaryGuardian?.name ?? l10n.childCardNoGuardian}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs3.copyWith(
                    fontSize: 11,
                    color: tokens.inkMuted,
                  ),
                );
                final visitText = Text(
                  child.lastVisitDate != null
                      ? _formatDate(child.lastVisitDate!)
                      : l10n.childCardNoVisits,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 11,
                    color: tokens.inkMuted,
                  ),
                );

                if (stackMeta) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      originText,
                      const SizedBox(height: 2),
                      visitText,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: originText),
                    const SizedBox(width: 8),
                    visitText,
                  ],
                );
              },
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
    return FDivider(
      axis: .vertical,
      style: .delta(
        color: color,
        width: 1,
        padding: .value(const EdgeInsets.symmetric(horizontal: 10)),
      ),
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
          maxLines: 2,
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
