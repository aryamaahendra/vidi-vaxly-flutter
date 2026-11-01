import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/visit_providers.dart';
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final growthHistoryAsync = ref.watch(childGrowthHistoryProvider(child.id));

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant.withAlpha(120)),
      ),
      color: colorScheme.surfaceContainerLowest,
      child: Padding(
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
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (latestPoint != null)
                      Text(
                        'Last: ${KmsCard.formatDate(latestPoint.visitDate)}',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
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
                        icon: Icons.monitor_weight_outlined,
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
                        icon: Icons.height_rounded,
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
                        icon: Icons.face_retouching_natural_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Trend Chart
                GrowthTrendChart(points: points),

                if (points.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const Divider(height: 1),
                  const SizedBox(height: 16),

                  // Measurement History Table with Deltas
                  Text(
                    'Measurement History',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      horizontalMargin: 8,
                      columnSpacing: 16,
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Age')),
                        DataColumn(label: Text('Weight')),
                        DataColumn(label: Text('Height')),
                        DataColumn(label: Text('Head Circ.')),
                        DataColumn(label: Text('Weight Δ')),
                        DataColumn(label: Text('Height Δ')),
                      ],
                      rows: points.reversed.map((p) {
                        return DataRow(
                          cells: [
                            DataCell(Text(KmsCard.formatDate(p.visitDate))),
                            DataCell(
                              Text(KmsCard.formatAge(child.dateOfBirth)),
                            ),
                            DataCell(Text('${p.measurement.weightKg} kg')),
                            DataCell(Text('${p.measurement.heightCm} cm')),
                            DataCell(
                              Text(
                                p.measurement.headCircumferenceCm != null
                                    ? '${p.measurement.headCircumferenceCm} cm'
                                    : '—',
                              ),
                            ),
                            DataCell(
                              Text(
                                _formatDelta(p.weightDeltaKg, 'kg'),
                                style: TextStyle(
                                  color: (p.weightDeltaKg ?? 0) >= 0
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            DataCell(
                              Text(
                                _formatDelta(p.heightDeltaCm, 'cm'),
                                style: TextStyle(
                                  color: (p.heightDeltaCm ?? 0) >= 0
                                      ? Colors.green.shade700
                                      : Colors.red.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(Icons.error_outline, color: colorScheme.error),
                  const SizedBox(height: 8),
                  Text(
                    'Failed to load growth measurements',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ),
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
    required IconData icon,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(90),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 2,
            children: [
              Icon(icon, size: 14, color: colorScheme.primary),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            delta,
            style: theme.textTheme.labelSmall?.copyWith(
              color: isPositive ? Colors.green.shade700 : Colors.red.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
