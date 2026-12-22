import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/growth_measurement.dart';

/// Zero-package CustomPainter that graphs either weight-for-age (kg) or
/// height-for-age (cm) on separate Y-axes with proportional elapsed-time X spacing.
class GrowthTrendChartPainter extends CustomPainter {
  GrowthTrendChartPainter({
    required this.points,
    required this.showWeight,
    required this.showHeight,
    required this.primaryColor,
    required this.secondaryColor,
    required this.gridColor,
    required this.textColor,
    required this.axisTextStyle,
    required this.valueTextStyle,
    required this.formatDate,
    this.textScaler = TextScaler.noScaling,
  });

  final List<GrowthMeasurementPoint> points;
  final bool showWeight;
  final bool showHeight;
  final Color primaryColor;
  final Color secondaryColor;
  final Color gridColor;
  final Color textColor;
  final TextStyle axisTextStyle;
  final TextStyle valueTextStyle;
  final String Function(DateTime date) formatDate;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final sorted = List<GrowthMeasurementPoint>.from(points)
      ..sort((a, b) => a.visitDate.compareTo(b.visitDate));

    final useHeight = showHeight && !showWeight;
    final values = sorted
        .map((p) => useHeight ? p.measurement.heightCm : p.measurement.weightKg)
        .toList();
    final color = useHeight ? secondaryColor : primaryColor;
    final unit = useHeight ? 'cm' : 'kg';

    // Padding for chart axes & scaled labels
    final scaledAxis = axisTextStyle.fontSize != null
        ? textScaler.scale(axisTextStyle.fontSize!)
        : 12.0;
    final leftPad = math.max(46.0, scaledAxis * 4.2);
    const rightPad = 24.0;
    final topPad = math.max(24.0, scaledAxis * 2.1);
    final bottomPad = math.max(34.0, scaledAxis * 2.8);

    final chartWidth = size.width - leftPad - rightPad;
    final chartHeight = size.height - topPad - bottomPad;

    if (chartWidth <= 0 || chartHeight <= 0) return;

    // Y domain
    double minVal = values.reduce(math.min);
    double maxVal = values.reduce(math.max);
    if (minVal == maxVal) {
      minVal = math.max(0, minVal - 2);
      maxVal = maxVal + 2;
    } else {
      final range = maxVal - minVal;
      minVal = math.max(0, minVal - range * 0.15);
      maxVal = maxVal + range * 0.15;
    }

    // X domain based on actual elapsed timestamps (not equal index spacing)
    final firstMs = sorted.first.visitDate.millisecondsSinceEpoch.toDouble();
    final lastMs = sorted.last.visitDate.millisecondsSinceEpoch.toDouble();
    final spanMs = lastMs - firstMs;

    double getX(int index) {
      if (sorted.length == 1 || spanMs <= 0) {
        return leftPad + chartWidth / 2;
      }
      final ms = sorted[index].visitDate.millisecondsSinceEpoch.toDouble();
      return leftPad + ((ms - firstMs) / spanMs) * chartWidth;
    }

    double getY(double value) {
      final norm = (value - minVal) / (maxVal - minVal);
      return topPad + chartHeight * (1 - norm);
    }

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    final axisPaint = Paint()
      ..color = textColor.withValues(alpha: 0.6)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const gridSteps = 4;
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    );

    for (int i = 0; i <= gridSteps; i++) {
      final yNorm = i / gridSteps;
      final y = topPad + chartHeight * (1 - yNorm);
      final value = minVal + (maxVal - minVal) * yNorm;

      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - rightPad, y),
        gridPaint,
      );

      textPainter.text = TextSpan(
        text: value.toStringAsFixed(1),
        style: axisTextStyle.copyWith(color: textColor),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(leftPad - textPainter.width - 6, y - textPainter.height / 2),
      );
    }

    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(size.width - rightPad, topPad + chartHeight),
      axisPaint,
    );

    // Draw X-axis labels with collision avoidance so labels never crowd.
    double? lastLabelRight;
    const minLabelGap = 12.0;
    for (int i = 0; i < sorted.length; i++) {
      final x = getX(i);
      final isFirst = i == 0;
      final isLast = i == sorted.length - 1;
      textPainter.text = TextSpan(
        text: formatDate(sorted[i].visitDate),
        style: axisTextStyle.copyWith(color: textColor),
      );
      textPainter.layout();
      final left = (x - textPainter.width / 2)
          .clamp(0.0, math.max(0.0, size.width - textPainter.width))
          .toDouble();
      final right = left + textPainter.width;
      if (!isFirst && !isLast && lastLabelRight != null) {
        if (left < lastLabelRight + minLabelGap) {
          continue;
        }
      }
      // Keep the first/last labels visible; skip penultimate if it collides with last.
      if (lastLabelRight != null &&
          !isLast &&
          left < lastLabelRight + minLabelGap) {
        continue;
      }
      textPainter.paint(canvas, Offset(left, topPad + chartHeight + 6));
      lastLabelRight = right;
    }

    // Draw series line and points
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

    double? lastValueRight;
    for (int i = 0; i < values.length; i++) {
      final x = getX(i);
      final y = getY(values[i]);

      canvas.drawCircle(Offset(x, y), 5, pointPaint);
      canvas.drawCircle(Offset(x, y), 5, pointStroke);

      final isEdge = i == 0 || i == values.length - 1;
      textPainter.text = TextSpan(
        text: '${values[i].toStringAsFixed(1)} $unit',
        style: valueTextStyle.copyWith(color: color),
      );
      textPainter.layout();
      final labelLeft = (x - textPainter.width / 2)
          .clamp(0.0, math.max(0.0, size.width - textPainter.width))
          .toDouble();
      final labelRight = labelLeft + textPainter.width;
      if (!isEdge &&
          lastValueRight != null &&
          labelLeft < lastValueRight + 8.0) {
        continue;
      }
      textPainter.paint(
        canvas,
        Offset(labelLeft, math.max(0.0, y - textPainter.height - 6)),
      );
      lastValueRight = labelRight;
    }
  }

  @override
  bool shouldRepaint(covariant GrowthTrendChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.showWeight != showWeight ||
        oldDelegate.showHeight != showHeight ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.textColor != textColor ||
        oldDelegate.textScaler != textScaler;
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
  // Mutually exclusive so kg and cm never share a distorted Y-axis.
  bool _showHeight = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    if (widget.points.isEmpty) {
      return Container(
        constraints: BoxConstraints(minHeight: widget.height),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.muted.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(tokens.innerRadius),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              RemixIcons.line_chart_line,
              size: 40,
              color: colors.mutedForeground.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.growthEmptyMessage,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
          ],
        ),
      );
    }

    final primaryColor = tokens.tealDeep;
    final secondaryColor = colors.foreground;
    final gridColor = tokens.divider;
    final textColor = tokens.inkMuted;
    final axisTextStyle = AppTheme.monoTextStyle(
      context,
      fontSize: typography.body.xs.fontSize,
      color: textColor,
    );
    final valueTextStyle = AppTheme.monoTextStyle(
      context,
      fontSize: typography.body.xs.fontSize,
      fontWeight: FontWeight.w600,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Mutually exclusive metric toggles (separate scales for kg vs cm)
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 6,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FButton(
                key: const Key('growth_chart_toggle_weight'),
                variant: !_showHeight ? .primary : .outline,
                onPress: () => setState(() => _showHeight = false),
                child: Text(l10n.growthWeightLabel),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FButton(
                key: const Key('growth_chart_toggle_height'),
                variant: _showHeight ? .primary : .outline,
                onPress: () => setState(() => _showHeight = true),
                child: Text(l10n.growthHeightLabel),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        SizedBox(
          height: widget.height,
          child: CustomPaint(
            key: const Key('growth_trend_chart_canvas'),
            painter: GrowthTrendChartPainter(
              points: widget.points,
              showWeight: !_showHeight,
              showHeight: _showHeight,
              primaryColor: primaryColor,
              secondaryColor: secondaryColor,
              gridColor: gridColor,
              textColor: textColor,
              axisTextStyle: axisTextStyle,
              valueTextStyle: valueTextStyle,
              textScaler: MediaQuery.textScalerOf(context),
              formatDate: (date) => formatUtcDate(date, l10n: l10n),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}
