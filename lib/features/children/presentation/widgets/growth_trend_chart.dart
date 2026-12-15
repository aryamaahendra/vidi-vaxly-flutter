import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/growth_measurement.dart';

/// Zero-package CustomPainter that graphs weight-for-age and/or height-for-age.
/// Draws axes, gridlines, data points, and connection lines cleanly.
class GrowthTrendChartPainter extends CustomPainter {
  GrowthTrendChartPainter({
    required this.points,
    required this.showWeight,
    required this.showHeight,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gridColor,
    required this.textColor,
  });

  final List<GrowthMeasurementPoint> points;
  final bool showWeight;
  final bool showHeight;
  final Color primaryColor;
  final Color secondaryColor;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    // Padding for chart axes & labels
    const leftPad = 45.0;
    const rightPad = 20.0;
    const topPad = 25.0;
    const bottomPad = 35.0;

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    if (chartWidth <= 0 || chartHeight <= 0) return;

    // Calculate min & max values for domain (X = chronological index / date) and range (Y = value)
    double minVal = double.infinity;
    double maxVal = -double.infinity;

    for (final p in points) {
      if (showWeight) {
        minVal = math.min(minVal, p.measurement.weightKg);
        maxVal = math.max(maxVal, p.measurement.weightKg);
      }
      if (showHeight) {
        minVal = math.min(minVal, p.measurement.heightCm);
        maxVal = math.max(maxVal, p.measurement.heightCm);
      }
    }

    if (minVal == double.infinity) {
      minVal = 0;
      maxVal = 10;
    }

    // Add safe buffer to min & max
    if (minVal == maxVal) {
      minVal = math.max(0, minVal - 2);
      maxVal = maxVal + 2;
    } else {
      final range = maxVal - minVal;
      minVal = math.max(0, minVal - range * 0.15);
      maxVal = maxVal + range * 0.15;
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final axisPaint = Paint()
      ..color = textColor.withAlpha(150)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Draw horizontal grid lines and Y-axis values
    const gridSteps = 4;
    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (int i = 0; i <= gridSteps; i++) {
      final yNorm = i / gridSteps;
      final y = topPad + chartHeight * (1 - yNorm);
      final value = minVal + (maxVal - minVal) * yNorm;

      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );

      // Y-axis label
      textPainter.text = TextSpan(
        text: value.toStringAsFixed(1),
        style: TextStyle(color: textColor, fontSize: 10),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(leftPad - textPainter.width - 6, y - textPainter.height / 2),
      );
    }

    // Draw bottom X axis line
    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(size.width - rightPad, topPad + chartHeight),
      axisPaint,
    );

    // Coordinate mapping helper
    double getX(int index) {
      if (points.length == 1) {
        return leftPad + chartWidth / 2;
      }
      return leftPad + (index / (points.length - 1)) * chartWidth;
    }

    double getY(double value) {
      final norm = (value - minVal) / (maxVal - minVal);
      return topPad + chartHeight * (1 - norm);
    }

    // Draw X-axis labels
    for (int i = 0; i < points.length; i++) {
      final x = getX(i);
      final p = points[i];
      final monthDay = '${p.visitDate.month}/${p.visitDate.day}';

      textPainter.text = TextSpan(
        text: monthDay,
        style: TextStyle(color: textColor, fontSize: 10),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, topPad + chartHeight + 6),
      );
    }

    // Draw Series Lines and Points
    void drawSeries({
      required List<double> values,
      required Color color,
      required String unit,
    }) {
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final pointPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final pointStroke = Paint()
        ..color = gridColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      final path = Path();
      for (int i = 0; i < values.length; i++) {
        final x = getX(i);
        final y = getY(values[i]);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      if (values.length > 1) {
        canvas.drawPath(path, linePaint);
      }

      for (int i = 0; i < values.length; i++) {
        final x = getX(i);
        final y = getY(values[i]);

        // Draw dot
        canvas.drawCircle(Offset(x, y), 5, pointPaint);
        canvas.drawCircle(Offset(x, y), 5, pointStroke);

        // Small value tooltip label above point
        textPainter.text = TextSpan(
          text: '${values[i]} $unit',
          style: TextStyle(
            color: color,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        );
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(x - textPainter.width / 2, y - textPainter.height - 4),
        );
      }
    }

    if (showWeight) {
      drawSeries(
        values: points.map((p) => p.measurement.weightKg).toList(),
        color: primaryColor,
        unit: 'kg',
      );
    }

    if (showHeight) {
      drawSeries(
        values: points.map((p) => p.measurement.heightCm).toList(),
        color: secondaryColor,
        unit: 'cm',
      );
    }
  }

  @override
  bool shouldRepaint(covariant GrowthTrendChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.showWeight != showWeight ||
        oldDelegate.showHeight != showHeight ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor;
  }
}

/// Zero-package Flutter custom paint chart widget for displaying child growth trends.
class GrowthTrendChart extends StatefulWidget {
  const GrowthTrendChart({super.key, required this.points, this.height = 220});

  final List<GrowthMeasurementPoint> points;
  final double height;

  @override
  State<GrowthTrendChart> createState() => _GrowthTrendChartState();
}

class _GrowthTrendChartState extends State<GrowthTrendChart> {
  bool _showWeight = true;
  bool _showHeight = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    if (widget.points.isEmpty) {
      return Container(
        constraints: BoxConstraints(minHeight: widget.height),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.muted.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              FLucideIcons.lineChart,
              size: 40,
              color: colors.mutedForeground.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.growthEmptyMessage,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
          ],
        ),
      );
    }

    final primaryColor = colors.primary;
    final secondaryColor = colors.secondaryForeground;
    final gridColor = colors.border;
    final textColor = colors.mutedForeground;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Metric toggles (Weight vs Height)
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 6,
          children: [
            FButton(
              key: const Key('growth_chart_toggle_weight'),
              variant: _showWeight ? .primary : .outline,
              prefix: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _showWeight
                      ? colors.primaryForeground
                      : primaryColor.withValues(alpha: 0.4),
                ),
              ),
              onPress: () {
                if (_showWeight && !_showHeight) {
                  return; // Keep at least one selected
                }
                setState(() => _showWeight = !_showWeight);
              },
              child: Text(context.l10n.growthWeightLabel),
            ),
            FButton(
              key: const Key('growth_chart_toggle_height'),
              variant: _showHeight ? .primary : .outline,
              prefix: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _showHeight
                      ? colors.primaryForeground
                      : secondaryColor.withValues(alpha: 0.4),
                ),
              ),
              onPress: () {
                if (_showHeight && !_showWeight) {
                  return; // Keep at least one selected
                }
                setState(() => _showHeight = !_showHeight);
              },
              child: Text(context.l10n.growthHeightLabel),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Custom Paint Chart with safe bounded size
        SizedBox(
          height: widget.height,
          child: CustomPaint(
            key: const Key('growth_trend_chart_canvas'),
            painter: GrowthTrendChartPainter(
              points: widget.points,
              showWeight: _showWeight,
              showHeight: _showHeight,
              primaryColor: primaryColor,
              secondaryColor: secondaryColor,
              gridColor: gridColor,
              textColor: textColor,
            ),
            child: Container(),
          ),
        ),
      ],
    );
  }
}
