import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../utils/clinical_formatters.dart';
import '../l10n/enum_localizer.dart';
import '../models/child_list_item.dart';
import '../models/immunization_status.dart';
import 'app_surface_card.dart';
import 'child_card_header.dart';
import 'child_card_details.dart';
import 'status_badge.dart';

/// Clinical Dossier card view for a single child in compact and medium widths.
class ChildCard extends StatelessWidget {
  const ChildCard({super.key, required this.child, required this.onTap})
    : _home = false;

  const ChildCard.home({super.key, required this.child, required this.onTap})
    : _home = true;

  final ChildListItem child;
  final bool _home;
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
    final primaryGuardian = child.guardians.firstOrNull;
    final status = _parsedStatus();

    final series = child.immunizationStatus?.seriesCompletion;
    final dosesText = series != null
        ? '${series.completedSeries}/${series.totalSeries}'
        : '—';

    final weightText = child.latestGrowthMeasurement != null
        ? formatWeightKg(child.latestGrowthMeasurement!.weightKg)
        : '—';

    final sexShort = child.sex.localizedShortLabel(l10n);

    final badge = status == null
        ? null
        : StatusBadge(
            label: status.localizedShortLabel(l10n),
            compact: !_home,
            type: switch (status) {
              ChildOverallStatus.overdue => StatusBadgeType.overdue,
              ChildOverallStatus.upToDate => StatusBadgeType.upToDate,
              ChildOverallStatus.completeForAge =>
                StatusBadgeType.completeForAge,
            },
          );
    final header = ChildCardHeader(
      compactIdentity: _home,
      id: child.id,
      name: child.name,
      recordLabel: child.isProvisional
          ? l10n.childCardProvisionalSync
          : child.medicalRecordId,
      status: _home ? null : badge,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('child_card_${child.id}'),
        onTap: onTap,
        padding: _home ? EdgeInsets.zero : const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_home)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                child: header,
              )
            else
              header,
            if (_home)
              ChildCardDetails(child: child, badge: badge)
            else ...[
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
                          Expanded(flex: 3, child: ageCell),
                          _MetricDivider(color: tokens.divider),
                          Expanded(flex: 2, child: seriesCell),
                          _MetricDivider(color: tokens.divider),
                          Expanded(flex: 2, child: weightCell),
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
                    style: typography.body.xs.copyWith(color: tokens.inkMuted),
                  );
                  final visitText = Text(
                    child.lastVisitDate != null
                        ? _formatDate(child.lastVisitDate!)
                        : l10n.childCardNoVisits,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: typography.body.xs.fontSize,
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
          style: typography.body.xs.copyWith(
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
                  fontSize: typography.body.sm.fontSize,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                )
              : typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
        ),
      ],
    );
  }
}
