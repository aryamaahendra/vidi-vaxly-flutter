import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/visit_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import 'growth_history_table.dart';
import 'growth_trend_chart.dart';
import 'kms_card.dart';

/// Growth measurement card providing summary tiles for the latest measurement,
/// zero-package CustomPaint trend chart, and a chronological history table with deltas.
class GrowthMeasurementCard extends ConsumerWidget {
  const GrowthMeasurementCard({super.key, required this.child});

  final ChildDetail child;

  static String _formatDelta(double? delta, String unit) {
    if (delta == null) return '—';
    final sign = delta > 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1)} $unit';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final growthHistoryAsync = ref.watch(childGrowthHistoryProvider(child.id));

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: growthHistoryAsync.when(
        data: (points) {
          // Latest measurement is the last point in the sorted chronological list
          final latestPoint = points.isNotEmpty ? points.last : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'Growth Measurements',
                    style: AppTheme.displayTextStyle(context, fontSize: 17),
                  ),
                  if (latestPoint != null)
                    Text(
                      'Last: ${KmsCard.formatDate(latestPoint.visitDate)}',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        color: tokens.inkMuted,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Summary Tiles (Weight, Height, Head Circumference)
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryTile(
                      context,
                      label: 'Weight',
                      value: latestPoint != null
                          ? '${latestPoint.measurement.weightKg} kg'
                          : '—',
                      delta: _formatDelta(latestPoint?.weightDeltaKg, 'kg'),
                      isPositive: (latestPoint?.weightDeltaKg ?? 0) >= 0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryTile(
                      context,
                      label: 'Height',
                      value: latestPoint != null
                          ? '${latestPoint.measurement.heightCm} cm'
                          : '—',
                      delta: _formatDelta(latestPoint?.heightDeltaCm, 'cm'),
                      isPositive: (latestPoint?.heightDeltaCm ?? 0) >= 0,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryTile(
                      context,
                      label: 'Head Circ.',
                      value:
                          latestPoint?.measurement.headCircumferenceCm != null
                          ? '${latestPoint!.measurement.headCircumferenceCm} cm'
                          : '—',
                      delta: _formatDelta(
                        latestPoint?.headCircumferenceDeltaCm,
                        'cm',
                      ),
                      isPositive:
                          (latestPoint?.headCircumferenceDeltaCm ?? 0) >= 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Trend Chart
              GrowthTrendChart(points: points),

              if (points.isNotEmpty) ...[
                const SizedBox(height: 20),
                const FDivider(),
                const SizedBox(height: 16),

                // Measurement History Table with Deltas
                Text(
                  'Measurement History',
                  style: AppTheme.displayTextStyle(context, fontSize: 15),
                ),
                const SizedBox(height: 8),

                GrowthHistoryTable(
                  points: points,
                  dateOfBirth: child.dateOfBirth,
                ),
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
                Icon(FLucideIcons.alertCircle, color: tokens.crimson),
                const SizedBox(height: 8),
                Text(
                  'Failed to load growth measurements',
                  style: context.theme.typography.body.sm.copyWith(
                    color: tokens.crimson,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryTile(
    BuildContext context, {
    required String label,
    required String value,
    required String delta,
    required bool isPositive,
  }) {
    final tokens = context.visualTokens;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.innerRadius),
        border: Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 2,
            children: [
              Text(
                label,
                style: context.theme.typography.body.xs2.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            delta,
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: isPositive ? tokens.primary : tokens.crimson,
            ),
          ),
        ],
      ),
    );
  }
}
