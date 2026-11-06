import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/growth_measurement.dart';
import '../models/immunization_record.dart';
import '../models/visit.dart';
import '../repositories/visits_repository.dart';
import 'clinical_events_provider.dart';

export '../models/create_visit_request.dart';
export '../models/growth_measurement.dart';
export '../models/immunization_record.dart';
export '../models/kipi_report.dart';
export '../models/update_visit_request.dart';
export '../models/visit.dart';
export '../repositories/visits_repository.dart'
    show visitsRepositoryProvider, VisitsRepository, MockVisitsRepository;

// =============================================================================
// Visits Query Providers (Shared across features)
// =============================================================================

/// Fetches the list of visits for a child.
///
/// Auto-retry is disabled to avoid hiding network/server errors.
final childVisitsProvider = FutureProvider.family<List<Visit>, String>((
  ref,
  childId,
) async {
  ref.watch(clinicalEpochProvider);
  final repository = ref.watch(visitsRepositoryProvider);
  return repository.getVisits(childId: childId);
}, retry: (retryCount, error) => null);

/// Fetches the details of a single visit by ID.
///
/// Auto-retry is disabled to avoid hiding network/server errors.
final visitDetailProvider = FutureProvider.family<Visit, String>((
  ref,
  visitId,
) async {
  ref.watch(clinicalEpochProvider);
  final repository = ref.watch(visitsRepositoryProvider);
  return repository.getVisit(visitId);
}, retry: (retryCount, error) => null);

// =============================================================================
// Derived Selectors
// =============================================================================

/// Extracts all prior persisted [ImmunizationRecord] entries for a child
/// across all completed/committed visits.
///
/// Used for linking a new KIPI report to a previously administered dose.
final childPriorImmunizationsProvider =
    Provider.family<AsyncValue<List<ImmunizationRecord>>, String>((
      ref,
      childId,
    ) {
      final visitsAsync = ref.watch(childVisitsProvider(childId));

      return visitsAsync.whenData((visits) {
        final records = <ImmunizationRecord>[];
        for (final visit in visits) {
          if (visit.isCommitted) {
            records.addAll(visit.immunizations);
          }
        }
        // Return in reverse chronological order (newest doses first)
        records.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return records;
      });
    });

/// Derives a chronological sequence of [GrowthMeasurementPoint]s with computed
/// weight (kg) and height (cm) deltas between consecutive measured visits.
///
/// Visits are ordered chronologically (oldest to newest) to calculate
/// deltas from previous measurement point:
/// - `weightDeltaKg = current.weightKg - previous.weightKg`
/// - `heightDeltaCm = current.heightCm - previous.heightCm`
final childGrowthHistoryProvider =
    Provider.family<AsyncValue<List<GrowthMeasurementPoint>>, String>((
      ref,
      childId,
    ) {
      final visitsAsync = ref.watch(childVisitsProvider(childId));

      return visitsAsync.whenData((visits) {
        // Filter visits with a growth measurement and sort oldest to newest
        final measuredVisits =
            visits.where((v) => v.growthMeasurement != null).toList()
              ..sort((a, b) => a.visitDate.compareTo(b.visitDate));

        final points = <GrowthMeasurementPoint>[];
        GrowthMeasurementPoint? previousPoint;

        for (final visit in measuredVisits) {
          final measurement = visit.growthMeasurement!;
          final double? weightDelta = previousPoint != null
              ? double.parse(
                  (measurement.weightKg - previousPoint.measurement.weightKg)
                      .toStringAsFixed(2),
                )
              : null;
          final double? heightDelta = previousPoint != null
              ? double.parse(
                  (measurement.heightCm - previousPoint.measurement.heightCm)
                      .toStringAsFixed(2),
                )
              : null;
          final double? headDelta =
              (previousPoint?.measurement.headCircumferenceCm != null &&
                  measurement.headCircumferenceCm != null)
              ? double.parse(
                  (measurement.headCircumferenceCm! -
                          previousPoint!.measurement.headCircumferenceCm!)
                      .toStringAsFixed(2),
                )
              : null;
          final int? daysSince = previousPoint != null
              ? visit.visitDate.difference(previousPoint.visitDate).inDays
              : null;

          final point = GrowthMeasurementPoint(
            measurement: measurement,
            visitDate: visit.visitDate,
            visitId: visit.id,
            weightDeltaKg: weightDelta,
            heightDeltaCm: heightDelta,
            headCircumferenceDeltaCm: headDelta,
            daysSincePrevious: daysSince,
          );

          points.add(point);
          previousPoint = point;
        }

        return points;
      });
    });
