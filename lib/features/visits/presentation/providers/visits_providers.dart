import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/uuid_utils.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/repositories/immunization_status_repository.dart';
import '../../../children/presentation/providers/children_providers.dart';
import '../../data/models/create_visit_request.dart';
import '../../data/models/growth_measurement.dart';
import '../../data/models/immunization_record.dart';
import '../../data/models/update_visit_request.dart';
import '../../data/models/visit.dart';
import '../../data/repositories/visits_repository.dart';

// =============================================================================
// Repository Provider
// =============================================================================

/// Provides [VisitsRepository], switching to [MockVisitsRepository]
/// when [AppConfig.useMockAuth] is true.
final visitsRepositoryProvider = Provider<VisitsRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockVisitsRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return VisitsRepository(apiClient: apiClient);
});

// =============================================================================
// Visits Query Providers
// =============================================================================

/// Fetches the list of visits for a child.
///
/// Auto-retry is disabled to avoid hiding network/server errors.
final childVisitsProvider = FutureProvider.family<List<Visit>, String>((
  ref,
  childId,
) async {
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
  final repository = ref.watch(visitsRepositoryProvider);
  return repository.getVisit(visitId);
}, retry: (retryCount, error) => null);

// =============================================================================
// Recommended Doses for Visit Date Provider
// =============================================================================

/// Query parameters for evaluating due/overdue doses on a selected visit date.
class RecommendedDosesQuery {
  const RecommendedDosesQuery({required this.childId, required this.asOfDate});

  final String childId;
  final String asOfDate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecommendedDosesQuery &&
          runtimeType == other.runtimeType &&
          childId == other.childId &&
          asOfDate == other.asOfDate;

  @override
  int get hashCode => childId.hashCode ^ asOfDate.hashCode;
}

/// Evaluates recommended (due and overdue) vaccine doses for a child
/// as of a specific clinical visit date.
///
/// Queries `GET /api/v1/immunizations/status/{childId}?asOf={visitDate}`.
final visitRecommendedDosesProvider =
    FutureProvider.family<ImmunizationStatus, RecommendedDosesQuery>((
      ref,
      query,
    ) async {
      final repository = ref.watch(immunizationStatusRepositoryProvider);
      final asOfDateTime = DateTime.tryParse(query.asOfDate);
      return repository.getStatus(query.childId, asOf: asOfDateTime);
    }, retry: (retryCount, error) => null);

// =============================================================================
// Smart Facility Selector (ADR 0012)
// =============================================================================

/// Result returned by [resolveSmartDefaultFacility].
sealed class FacilitySelectionResult {
  const FacilitySelectionResult();
}

/// Facility successfully resolved as default.
class FacilitySelected extends FacilitySelectionResult {
  const FacilitySelected(this.facility);
  final Facility facility;
}

/// Worker has no assigned facilities (staff role guard).
class NoAssignedFacilities extends FacilitySelectionResult {
  const NoAssignedFacilities();
}

/// Worker has assigned facilities, but none match the child's Wilayah.
/// Manual selection is required.
class AmbiguousFacilitySelection extends FacilitySelectionResult {
  const AmbiguousFacilitySelection(this.availableFacilities);
  final List<Facility> availableFacilities;
}

/// Resolves the default facility for a new visit encounter per ADR 0012.
///
/// Logic:
/// 1. If [assignedFacilities] is empty, returns [NoAssignedFacilities] (0-facility Staff guard).
/// 2. If [childWilayahId] is provided, checks for an assigned facility whose `wilayahId` matches.
///    - If found, selects it.
/// 3. If no direct Wilayah match:
///    - If [parentKecamatanWilayahId] is provided, checks for an assigned Puskesmas (or facility)
///      matching that Kecamatan Wilayah.
/// 4. If the worker has exactly one assigned facility, falls back to that sole facility.
/// 5. Otherwise, returns [AmbiguousFacilitySelection] requiring explicit picker choice.
FacilitySelectionResult resolveSmartDefaultFacility({
  required List<Facility> assignedFacilities,
  String? childWilayahId,
  String? parentKecamatanWilayahId,
}) {
  if (assignedFacilities.isEmpty) {
    return const NoAssignedFacilities();
  }

  // 1. Direct match with child's Wilayah (Desa/Kelurahan)
  if (childWilayahId != null && childWilayahId.isNotEmpty) {
    final directMatch = assignedFacilities
        .where((f) => f.wilayahId == childWilayahId)
        .firstOrNull;
    if (directMatch != null) {
      return FacilitySelected(directMatch);
    }
  }

  // 2. Match with parent Kecamatan (e.g. Kecamatan Puskesmas)
  if (parentKecamatanWilayahId != null && parentKecamatanWilayahId.isNotEmpty) {
    final kecamatanMatch = assignedFacilities
        .where((f) => f.wilayahId == parentKecamatanWilayahId)
        .firstOrNull;
    if (kecamatanMatch != null) {
      return FacilitySelected(kecamatanMatch);
    }
  }

  // 3. Fall back to worker's sole assigned facility
  if (assignedFacilities.length == 1) {
    return FacilitySelected(assignedFacilities.first);
  }

  // 4. Ambiguous: multiple facilities assigned, none matching child's region
  return AmbiguousFacilitySelection(assignedFacilities);
}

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
          records.addAll(visit.immunizations);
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

// =============================================================================
// Visit Submission & Draft Controller (with Idempotency Retry)
// =============================================================================

/// State machine for visit submission and retry.
class VisitSubmissionState {
  const VisitSubmissionState({
    required this.idempotencyKey,
    this.isLoading = false,
    this.visit,
    this.error,
  });

  /// The stable UUIDv4 key for this visit draft/session.
  final String idempotencyKey;

  /// Whether a submission or commit is currently in flight.
  final bool isLoading;

  /// The resulting Visit if successfully created, updated, or committed.
  final Visit? visit;

  /// The error if the latest attempt failed.
  final Object? error;

  bool get hasError => error != null;
  bool get isSuccess => visit != null && !isLoading && error == null;

  VisitSubmissionState copyWith({
    String? idempotencyKey,
    bool? isLoading,
    Visit? visit,
    Object? error,
    bool clearError = false,
    bool clearVisit = false,
  }) {
    return VisitSubmissionState(
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      isLoading: isLoading ?? this.isLoading,
      visit: clearVisit ? null : (visit ?? this.visit),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Controller managing visit creation, drafts, and retry stability.
///
/// Guarantees:
/// - One UUIDv4 [idempotencyKey] is generated when starting a visit draft.
/// - The EXACT same [idempotencyKey] is reused across network/timeout retries.
/// - A fresh key is generated ONLY when explicitly starting a new visit via [resetKey].
/// - Successfully saving or committing invalidates child visits and immunization status.
class VisitSubmissionNotifier extends Notifier<VisitSubmissionState> {
  @override
  VisitSubmissionState build() {
    return VisitSubmissionState(idempotencyKey: UuidUtils.v4());
  }

  VisitsRepository get _repository => ref.read(visitsRepositoryProvider);

  /// Explicitly resets the controller with a fresh UUIDv4 for a new visit encounter.
  void resetKey() {
    state = VisitSubmissionState(idempotencyKey: UuidUtils.v4());
  }

  /// Sets an existing draft visit into the controller (e.g. editing an uncommitted visit).
  void setDraft(Visit draft) {
    state = VisitSubmissionState(
      idempotencyKey: draft.idempotencyKey ?? state.idempotencyKey,
      visit: draft,
    );
  }

  /// Submits a new visit encounter (`POST /api/v1/visits`), reusing the stable [idempotencyKey].
  Future<Visit?> submitVisit(CreateVisitRequest request) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final visit = await _repository.createVisit(
        request,
        idempotencyKey: state.idempotencyKey,
      );

      state = state.copyWith(isLoading: false, visit: visit, clearError: true);

      _invalidateRelatedProviders(request.childId);
      return visit;
    } catch (e) {
      // Keep state.idempotencyKey unchanged so subsequent retry attempts
      // reuse the exact same key.
      state = state.copyWith(isLoading: false, error: e);
      return null;
    }
  }

  /// Updates an UNCOMMITTED draft visit (`PATCH /api/v1/visits/{id}`).
  Future<Visit?> updateDraft(
    String visitId,
    UpdateVisitRequest request, {
    required String childId,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final visit = await _repository.updateVisit(visitId, request);
      state = state.copyWith(isLoading: false, visit: visit, clearError: true);

      _invalidateRelatedProviders(childId);
      return visit;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
      return null;
    }
  }

  /// Finalizes an UNCOMMITTED draft visit (`POST /api/v1/visits/{id}/commit`).
  Future<Visit?> commitDraft(String visitId, {required String childId}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final visit = await _repository.commitVisit(visitId);
      state = state.copyWith(isLoading: false, visit: visit, clearError: true);

      _invalidateRelatedProviders(childId);
      return visit;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
      return null;
    }
  }

  void _invalidateRelatedProviders(String childId) {
    ref.invalidate(childVisitsProvider(childId));
    ref.invalidate(childPriorImmunizationsProvider(childId));
    ref.invalidate(childGrowthHistoryProvider(childId));
    ref.invalidate(childDetailProvider(childId));
    ref.invalidate(childrenRosterProvider);
  }
}

/// Provider for [VisitSubmissionNotifier].
final visitSubmissionProvider =
    NotifierProvider<VisitSubmissionNotifier, VisitSubmissionState>(
      VisitSubmissionNotifier.new,
    );
