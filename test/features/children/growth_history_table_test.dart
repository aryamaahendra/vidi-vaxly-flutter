import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/features/children/presentation/widgets/growth_history_table.dart';
import 'package:my_app/shared/models/growth_measurement.dart';
import 'package:my_app/shared/providers/visit_providers.dart';

void main() {
  Widget wrapWithTheme(Widget child, {double width = 400}) {
    return MediaQuery(
      data: MediaQueryData(size: Size(width, 800)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: FTheme(
          data: AppTheme.buildForui(ColorThemeId.sage),
          child: SizedBox(width: width, child: child),
        ),
      ),
    );
  }

  group('GrowthHistoryTable', () {
    testWidgets('renders measurement rows with deltas at 400px width', (
      tester,
    ) async {
      final dob = DateTime(2024, 1, 1);
      final points = [
        GrowthMeasurementPoint(
          visitId: 'v-1',
          visitDate: DateTime(2024, 3, 1),
          measurement: GrowthMeasurement(
            id: 'gm-1',
            visitId: 'v-1',
            weightKg: 5.2,
            heightCm: 58.0,
            headCircumferenceCm: 39.5,
            createdAt: DateTime(2024, 3, 1),
            updatedAt: DateTime(2024, 3, 1),
          ),
        ),
        GrowthMeasurementPoint(
          visitId: 'v-2',
          visitDate: DateTime(2024, 6, 1),
          measurement: GrowthMeasurement(
            id: 'gm-2',
            visitId: 'v-2',
            weightKg: 7.4,
            heightCm: 65.5,
            headCircumferenceCm: null,
            createdAt: DateTime(2024, 6, 1),
            updatedAt: DateTime(2024, 6, 1),
          ),
          weightDeltaKg: 2.2,
          heightDeltaCm: 7.5,
        ),
      ];

      await tester.pumpWidget(
        wrapWithTheme(
          GrowthHistoryTable(points: points, dateOfBirth: dob),
          width: 400,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Date'), findsOneWidget);
      expect(find.text('Age'), findsOneWidget);
      expect(find.text('Weight'), findsOneWidget);
      expect(find.text('Height'), findsOneWidget);
      expect(find.text('Head Circ.'), findsOneWidget);
      expect(find.text('Weight Δ'), findsOneWidget);
      expect(find.text('Height Δ'), findsOneWidget);

      expect(find.text('5.2 kg'), findsOneWidget);
      expect(find.text('7.4 kg'), findsOneWidget);
      expect(find.text('58.0 cm'), findsOneWidget);
      expect(find.text('65.5 cm'), findsOneWidget);
      expect(find.text('39.5 cm'), findsOneWidget);
      expect(find.text('—'), findsAtLeastNWidgets(1));
      expect(find.text('+2.2 kg'), findsOneWidget);
      expect(find.text('+7.5 cm'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });

    testWidgets('renders empty state when no measurements exist', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          GrowthHistoryTable(
            points: const [],
            dateOfBirth: DateTime(2024, 1, 1),
          ),
          width: 400,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No growth measurements recorded yet.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
