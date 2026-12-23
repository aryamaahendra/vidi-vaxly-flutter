import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/repositories/posyandu_schedules_repository.dart';

/// FutureProvider that fetches Posyandu Schedules for the calendar view.
///
/// Concurrently fetches `status=TODAY`, `status=UPCOMING`, and `status=COMPLETED`
/// (`page=1, pageSize=50`) and deduplicates by ID—matching the Home dashboard's
/// proven query strategy while also populating past completed sessions in the
/// `-14..+14` day calendar window.
/// Scopes `mySchedules=true` for `STAFF` and `mySchedules=false` for `ADMIN`.
/// Watches [clinicalEpochProvider] so clinical mutations refresh progress.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`).
final schedulesListProvider = FutureProvider<List<PosyanduScheduleListItem>>((
  ref,
) async {
  ref.watch(clinicalEpochProvider);
  final session = ref.watch(sessionProvider);
  final mySchedules = switch (session) {
    SessionAuthenticated(:final user) => user.role == UserRole.staff,
    _ => true,
  };
  final repository = ref.watch(posyanduSchedulesRepositoryProvider);

  final results = await Future.wait([
    repository.getSchedules(
      page: 1,
      pageSize: 50,
      status: PosyanduScheduleQueryStatus.today,
      mySchedules: mySchedules,
    ),
    repository.getSchedules(
      page: 1,
      pageSize: 50,
      status: PosyanduScheduleQueryStatus.upcoming,
      mySchedules: mySchedules,
    ),
    repository.getSchedules(
      page: 1,
      pageSize: 50,
      status: PosyanduScheduleQueryStatus.completed,
      mySchedules: mySchedules,
    ),
  ]);

  final seenIds = <String>{};
  final combined = <PosyanduScheduleListItem>[];
  for (final response in results) {
    for (final item in response.items) {
      if (seenIds.add(item.id)) {
        combined.add(item);
      }
    }
  }
  return combined;
}, retry: (retryCount, error) => null);

/// Filter options for the client-side Eligible Children roster on schedule detail.
enum EligibleChildrenRosterStatusFilter {
  all,
  pending,
  partial,
  served;

  String get label {
    return switch (this) {
      EligibleChildrenRosterStatusFilter.all => 'All',
      EligibleChildrenRosterStatusFilter.pending => 'Pending',
      EligibleChildrenRosterStatusFilter.partial => 'Partial',
      EligibleChildrenRosterStatusFilter.served => 'Served',
    };
  }
}

/// Urgency filter options for the client-side Eligible Children roster.
enum EligibleChildrenUrgencyFilter { all, overdue, onSchedule }

/// Immutable filter state for the schedule detail's eligible children roster.
class EligibleChildrenRosterFilter {
  const EligibleChildrenRosterFilter({
    this.status = EligibleChildrenRosterStatusFilter.all,
    this.urgency = EligibleChildrenUrgencyFilter.all,
    this.vaccineName,
  });

  final EligibleChildrenRosterStatusFilter status;
  final EligibleChildrenUrgencyFilter urgency;
  final String? vaccineName;

  int get activeFilterCount {
    var count = 0;
    if (status != EligibleChildrenRosterStatusFilter.all) count++;
    if (urgency != EligibleChildrenUrgencyFilter.all) count++;
    if (vaccineName != null && vaccineName!.isNotEmpty) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  EligibleChildrenRosterFilter copyWith({
    EligibleChildrenRosterStatusFilter? status,
    EligibleChildrenUrgencyFilter? urgency,
    String? vaccineName,
    bool clearVaccineName = false,
  }) {
    return EligibleChildrenRosterFilter(
      status: status ?? this.status,
      urgency: urgency ?? this.urgency,
      vaccineName: clearVaccineName ? null : (vaccineName ?? this.vaccineName),
    );
  }
}

/// Returns sorted distinct vaccine names present in the schedule's suggested doses.
List<String> extractAvailableVaccines(List<EligibleChild> children) {
  final vaccines = <String>{};
  for (final child in children) {
    for (final dose in child.suggestedDoses) {
      final name = dose.vaccineName.trim();
      if (name.isNotEmpty) vaccines.add(name);
    }
  }
  return vaccines.toList()..sort();
}

/// Filters the schedule detail's eligible children roster client-side by
/// service status, dose urgency, recommended vaccine, and search query.
List<EligibleChild> filterEligibleChildren({
  required List<EligibleChild> children,
  required EligibleChildrenRosterStatusFilter statusFilter,
  required String searchQuery,
  EligibleChildrenUrgencyFilter urgencyFilter =
      EligibleChildrenUrgencyFilter.all,
  String? vaccineName,
}) {
  final normalizedQuery = searchQuery.trim().toLowerCase();
  final normalizedVaccine = vaccineName?.trim().toLowerCase();

  return children.where((child) {
    // Status filter
    final statusMatch = switch (statusFilter) {
      EligibleChildrenRosterStatusFilter.all => true,
      EligibleChildrenRosterStatusFilter.pending =>
        child.serviceStatus == EligibleChildServiceStatus.pending,
      EligibleChildrenRosterStatusFilter.partial =>
        child.serviceStatus == EligibleChildServiceStatus.partial,
      EligibleChildrenRosterStatusFilter.served =>
        child.serviceStatus == EligibleChildServiceStatus.served,
    };
    if (!statusMatch) return false;

    // Dose urgency filter
    final hasOverdueDose = child.suggestedDoses.any((d) => d.isOverdue);
    final urgencyMatch = switch (urgencyFilter) {
      EligibleChildrenUrgencyFilter.all => true,
      EligibleChildrenUrgencyFilter.overdue => hasOverdueDose,
      EligibleChildrenUrgencyFilter.onSchedule => !hasOverdueDose,
    };
    if (!urgencyMatch) return false;

    // Recommended vaccine filter
    if (normalizedVaccine != null && normalizedVaccine.isNotEmpty) {
      final hasVaccine = child.suggestedDoses.any(
        (d) => d.vaccineName.trim().toLowerCase() == normalizedVaccine,
      );
      if (!hasVaccine) return false;
    }

    // Search query match (Child name or Medical Record ID)
    if (normalizedQuery.isNotEmpty) {
      final nameMatch = child.name.toLowerCase().contains(normalizedQuery);
      final mrMatch =
          child.medicalRecordId?.toLowerCase().contains(normalizedQuery) ??
          false;
      if (!nameMatch && !mrMatch) return false;
    }

    return true;
  }).toList();
}

/// FutureProvider family fetching a single Posyandu Schedule with complete details.
///
/// Watches [clinicalEpochProvider] so clinical mutations (visits recorded or updated)
/// automatically refresh schedule attendance metrics, vaccine dose counts, and child statuses.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`).
final scheduleDetailProvider = FutureProvider.autoDispose
    .family<PosyanduScheduleDetail, String>((ref, id) async {
      ref.watch(clinicalEpochProvider);
      final repository = ref.watch(posyanduSchedulesRepositoryProvider);
      return repository.getSchedule(id);
    }, retry: (retryCount, error) => null);
