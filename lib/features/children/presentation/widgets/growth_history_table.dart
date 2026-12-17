import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/l10n/l10n_extensions.dart';
import 'package:my_app/core/utils/date_utils.dart';
import 'package:my_app/shared/utils/clinical_formatters.dart';
import 'package:my_app/shared/providers/visit_providers.dart';

/// Compact, horizontally scrollable Forui-styled table displaying growth
/// measurement history and deltas.
class GrowthHistoryTable extends StatelessWidget {
  const GrowthHistoryTable({
    super.key,
    required this.points,
    required this.dateOfBirth,
  });

  final List<GrowthMeasurementPoint> points;
  final DateTime dateOfBirth;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    if (points.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          l10n.growthEmptyMessage,
          style: typography.body.xs.copyWith(color: colors.mutedForeground),
        ),
      );
    }

    final headerStyle = typography.body.xs2.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.mutedForeground,
    );
    final monoStyle = AppTheme.monoTextStyle(context, fontSize: 12);
    final bodyStyle = typography.body.xs2.copyWith(color: colors.foreground);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: colors.muted.withValues(alpha: 0.45),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(9),
                ),
              ),
              child: Row(
                children: [
                  _HeaderCell(
                    l10n.growthTableColDate,
                    width: 96,
                    style: headerStyle,
                  ),
                  _HeaderCell(
                    l10n.growthTableColAge,
                    width: 76,
                    style: headerStyle,
                  ),
                  _HeaderCell(
                    l10n.growthTableColWeight,
                    width: 76,
                    style: headerStyle,
                  ),
                  _HeaderCell(
                    l10n.growthTableColHeight,
                    width: 76,
                    style: headerStyle,
                  ),
                  _HeaderCell(
                    l10n.growthTableColHeadCirc,
                    width: 84,
                    style: headerStyle,
                  ),
                  _HeaderCell(
                    l10n.growthTableColWeightDelta,
                    width: 80,
                    style: headerStyle,
                  ),
                  _HeaderCell(
                    l10n.growthTableColHeightDelta,
                    width: 80,
                    style: headerStyle,
                  ),
                ],
              ),
            ),
            const FDivider(),
            ...points.reversed.toList().asMap().entries.map((entry) {
              final index = entry.key;
              final p = entry.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (index > 0) const FDivider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        _DataCell(
                          formatUtcDate(p.visitDate, l10n: l10n),
                          width: 96,
                          style: monoStyle,
                        ),
                        _DataCell(
                          formatChildAge(dateOfBirth, l10n: l10n),
                          width: 76,
                          style: bodyStyle,
                        ),
                        _DataCell(
                          '${p.measurement.weightKg} kg',
                          width: 76,
                          style: monoStyle,
                        ),
                        _DataCell(
                          '${p.measurement.heightCm} cm',
                          width: 76,
                          style: monoStyle,
                        ),
                        _DataCell(
                          p.measurement.headCircumferenceCm != null
                              ? '${p.measurement.headCircumferenceCm} cm'
                              : '—',
                          width: 84,
                          style: monoStyle,
                        ),
                        _DataCell(
                          _formatDelta(p.weightDeltaKg, 'kg'),
                          width: 80,
                          style: monoStyle.copyWith(
                            color: _deltaColor(context, p.weightDeltaKg),
                          ),
                        ),
                        _DataCell(
                          _formatDelta(p.heightDeltaCm, 'cm'),
                          width: 80,
                          style: monoStyle.copyWith(
                            color: _deltaColor(context, p.heightDeltaCm),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  static String _formatDelta(double? delta, String unit) {
    if (delta == null) return '—';
    final sign = delta >= 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1)} $unit';
  }

  static Color _deltaColor(BuildContext context, double? delta) {
    if (delta == null) return context.theme.colors.mutedForeground;
    if (delta > 0) return context.theme.colors.primary;
    if (delta < 0) return context.theme.colors.error;
    return context.theme.colors.mutedForeground;
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.text, {required this.width, required this.style});

  final String text;
  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(text, style: style),
    );
  }
}

class _DataCell extends StatelessWidget {
  const _DataCell(this.text, {required this.width, required this.style});

  final String text;
  final double width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Text(text, style: style),
    );
  }
}
