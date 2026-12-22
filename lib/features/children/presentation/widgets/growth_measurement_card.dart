import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/visit_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import 'growth_trend_chart.dart';

/// Growth Trend & History card matching ChildDetailPage.tsx:
/// Header with record count, trend chart, and divider-separated chronological list with deltas.
class GrowthMeasurementCard extends ConsumerWidget {
  const GrowthMeasurementCard({super.key, required this.child});

  final ChildDetail child;

  static String _formatDelta(double? delta, String unit) {
    if (delta == null) return '';
    final sign = delta >= 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1)} $unit';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final growthHistoryAsync = ref.watch(childGrowthHistoryProvider(child.id));

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: growthHistoryAsync.when(
        data: (points) {
          final reversed = points.reversed.toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.growthCardTitle,
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: 16,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  Text(
                    l10n.growthRecordsCount(points.length),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (points.isEmpty)
                Text(
                  l10n.growthEmptyMessage,
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                )
              else ...[
                GrowthTrendChart(points: points),
                const SizedBox(height: 12),
                Container(height: 1, color: tokens.divider),
                for (int i = 0; i < reversed.length; i++) ...[
                  if (i > 0) Container(height: 1, color: tokens.divider),
                  _GrowthHistoryRow(
                    point: reversed[i],
                    previousPoint: i + 1 < reversed.length
                        ? reversed[i + 1]
                        : null,
                    formatDelta: _formatDelta,
                  ),
                ],
              ],
            ],
          );
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: FCircularProgress(),
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(RemixIcons.error_warning_line, color: tokens.crimson),
                const SizedBox(height: 8),
                Text(
                  l10n.growthLoadError,
                  textAlign: TextAlign.center,
                  style: typography.body.sm.copyWith(color: tokens.crimson),
                ),
                const SizedBox(height: 12),
                FButton(
                  key: const Key('growth_retry_button'),
                  variant: .outline,
                  prefix: const Icon(RemixIcons.refresh_line, size: 16),
                  onPress: () =>
                      ref.invalidate(childGrowthHistoryProvider(child.id)),
                  child: Text(l10n.commonRetry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GrowthHistoryRow extends StatelessWidget {
  const _GrowthHistoryRow({
    required this.point,
    required this.previousPoint,
    required this.formatDelta,
  });

  final GrowthMeasurementPoint point;
  final GrowthMeasurementPoint? previousPoint;
  final String Function(double?, String) formatDelta;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final monoStyle = AppTheme.monoTextStyle(
      context,
      fontSize: 12,
      color: tokens.ink,
    );
    final daysSincePrev = previousPoint != null
        ? point.visitDate.difference(previousPoint!.visitDate).inDays
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                formatUtcDate(point.visitDate, l10n: context.l10n),
                style: monoStyle.copyWith(fontWeight: FontWeight.w600),
              ),
              if (daysSincePrev != null)
                Text(
                  context.l10n.growthDaysSincePrev(daysSincePrev),
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 11,
                    color: tokens.inkMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MetricPart(
                prefix: context.l10n.growthWeightShort,
                value: '${point.measurement.weightKg.toStringAsFixed(1)} kg',
                delta: formatDelta(point.weightDeltaKg, 'kg'),
                isPositive: (point.weightDeltaKg ?? 0) >= 0,
              ),
              Text('·', style: monoStyle),
              _MetricPart(
                prefix: context.l10n.growthHeightShort,
                value: '${point.measurement.heightCm.toStringAsFixed(1)} cm',
                delta: formatDelta(point.heightDeltaCm, 'cm'),
                isPositive: (point.heightDeltaCm ?? 0) >= 0,
              ),
              if (point.measurement.headCircumferenceCm != null) ...[
                Text('·', style: monoStyle),
                _MetricPart(
                  prefix: context.l10n.growthHeadCircShort,
                  value:
                      '${point.measurement.headCircumferenceCm!.toStringAsFixed(1)} cm',
                  delta: formatDelta(point.headCircumferenceDeltaCm, 'cm'),
                  isPositive: (point.headCircumferenceDeltaCm ?? 0) >= 0,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricPart extends StatelessWidget {
  const _MetricPart({
    required this.prefix,
    required this.value,
    required this.delta,
    required this.isPositive,
  });

  final String prefix;
  final String value;
  final String delta;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final monoStyle = AppTheme.monoTextStyle(
      context,
      fontSize: 12,
      color: tokens.ink,
    );

    return Wrap(
      spacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(prefix, style: monoStyle),
        Text(value, style: monoStyle),
        if (delta.isNotEmpty)
          Text(
            delta,
            style: monoStyle.copyWith(
              color: isPositive ? tokens.tealDeep : tokens.crimson,
            ),
          ),
      ],
    );
  }
}
