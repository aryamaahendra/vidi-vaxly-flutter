import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/forui_wrapper.dart';
import '../../../../shared/models/growth_measurement.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import 'growth_trend_chart.dart';

Widget _chartWrapper(Widget child) {
  return ForuiWrapper(
    child: FScaffold(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: AppSurfaceCard(
              padding: const EdgeInsets.all(16),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

final _previewPoints = [
  GrowthMeasurementPoint(
    visitId: 'v1',
    visitDate: DateTime(2023, 7, 15),
    measurement: GrowthMeasurement(
      id: 'm1',
      visitId: 'v1',
      weightKg: 3.5,
      heightCm: 50.0,
      headCircumferenceCm: 35.0,
      createdAt: DateTime(2023, 7, 15),
      updatedAt: DateTime(2023, 7, 15),
    ),
  ),
  GrowthMeasurementPoint(
    visitId: 'v2',
    visitDate: DateTime(2023, 8, 15),
    measurement: GrowthMeasurement(
      id: 'm2',
      visitId: 'v2',
      weightKg: 4.2,
      heightCm: 54.0,
      headCircumferenceCm: 37.0,
      createdAt: DateTime(2023, 8, 15),
      updatedAt: DateTime(2023, 8, 15),
    ),
    weightDeltaKg: 0.7,
    heightDeltaCm: 4.0,
  ),
  GrowthMeasurementPoint(
    visitId: 'v3',
    visitDate: DateTime(2023, 9, 15),
    measurement: GrowthMeasurement(
      id: 'm3',
      visitId: 'v3',
      weightKg: 5.1,
      heightCm: 58.0,
      headCircumferenceCm: 38.5,
      createdAt: DateTime(2023, 9, 15),
      updatedAt: DateTime(2023, 9, 15),
    ),
    weightDeltaKg: 0.9,
    heightDeltaCm: 4.0,
  ),
  GrowthMeasurementPoint(
    visitId: 'v4',
    visitDate: DateTime(2023, 10, 15),
    measurement: GrowthMeasurement(
      id: 'm4',
      visitId: 'v4',
      weightKg: 5.8,
      heightCm: 61.5,
      headCircumferenceCm: 40.0,
      createdAt: DateTime(2023, 10, 15),
      updatedAt: DateTime(2023, 10, 15),
    ),
    weightDeltaKg: 0.7,
    heightDeltaCm: 3.5,
  ),
];

@Preview(name: 'Growth Trend Chart Multiple Points', group: 'Growth Chart')
Widget growthTrendChartMultiPreview() =>
    _chartWrapper(GrowthTrendChart(points: _previewPoints));

@Preview(name: 'Growth Trend Chart Single Point', group: 'Growth Chart')
Widget growthTrendChartSinglePreview() =>
    _chartWrapper(GrowthTrendChart(points: [_previewPoints.first]));

@Preview(name: 'Growth Trend Chart Empty State', group: 'Growth Chart')
Widget growthTrendChartEmptyPreview() =>
    _chartWrapper(const GrowthTrendChart(points: []));
