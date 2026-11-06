import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/repositories/facility_repository.dart';
import '../../../../shared/repositories/posyandu_schedules_repository.dart';

/// Immutable query filter state for the Posyandu Schedules roster.
class SchedulesFilterState {
  const SchedulesFilterState({
    this.page = 1,
    this.pageSize = 15,
    this.status,
    this.mySchedules,
    this.facilityId,
    this.search,
    this.defaultMySchedules,
  });

  final bool? defaultMySchedules;

  final int page;
  final int pageSize;
  final PosyanduScheduleStatus? status;
  final bool? mySchedules;
  final String? facilityId;
  final String? search;
  bool get hasActiveFilters =>
      (search != null && search!.trim().isNotEmpty) ||
      status != null ||
      facilityId != null ||
      (defaultMySchedules != null && mySchedules != defaultMySchedules);

  SchedulesFilterState copyWith({
    int? page,
    int? pageSize,
    PosyanduScheduleStatus? status,
    bool clearStatus = false,
    bool? mySchedules,
    bool clearMySchedules = false,
    String? facilityId,
    bool clearFacilityId = false,
    String? search,
    bool clearSearch = false,
    bool? defaultMySchedules,
  }) {
    return SchedulesFilterState(
      defaultMySchedules: defaultMySchedules ?? this.defaultMySchedules,
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      status: clearStatus ? null : (status ?? this.status),
      mySchedules: clearMySchedules ? null : (mySchedules ?? this.mySchedules),
      facilityId: clearFacilityId ? null : (facilityId ?? this.facilityId),
      search: clearSearch ? null : (search ?? this.search),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchedulesFilterState &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          status == other.status &&
          mySchedules == other.mySchedules &&
          facilityId == other.facilityId &&
          search == other.search &&
          defaultMySchedules == other.defaultMySchedules;

  @override
  int get hashCode => Object.hash(
    page,
    pageSize,
    status,
    mySchedules,
    facilityId,
    search,
    defaultMySchedules,
  );
}

/// Manages filter and pagination state for Posyandu Schedules.
///
/// Role defaults:
/// `STAFF` -> `mySchedules = true`
/// `ADMIN` -> `mySchedules = false`
/// Every filter mutation resets `page` to 1.
class SchedulesFilterNotifier extends Notifier<SchedulesFilterState> {
  bool _resolveDefaultMySchedules({required bool isBuild}) {
    final session = isBuild
        ? ref.watch(sessionProvider)
        : ref.read(sessionProvider);
    return switch (session) {
      SessionAuthenticated(:final user) => user.role == UserRole.staff,
      _ => true,
    };
  }

  @override
  SchedulesFilterState build() {
    final defaultMySchedules = _resolveDefaultMySchedules(isBuild: true);
    return SchedulesFilterState(
      mySchedules: defaultMySchedules,
      defaultMySchedules: defaultMySchedules,
    );
  }

  void setPage(int page) {
    if (page == state.page) return;
    state = state.copyWith(page: page);
  }

  void setStatus(PosyanduScheduleStatus? status) {
    state = state.copyWith(
      page: 1,
      status: status,
      clearStatus: status == null,
    );
  }

  void toggleMySchedules() {
    final current = state.mySchedules ?? false;
    state = state.copyWith(page: 1, mySchedules: !current);
  }

  void setMySchedules(bool? mySchedules) {
    state = state.copyWith(
      page: 1,
      mySchedules: mySchedules,
      clearMySchedules: mySchedules == null,
    );
  }

  void setFacilityId(String? facilityId) {
    state = state.copyWith(
      page: 1,
      facilityId: facilityId,
      clearFacilityId: facilityId == null || facilityId.trim().isEmpty,
    );
  }

  void setSearch(String? search) {
    state = state.copyWith(
      page: 1,
      search: search,
      clearSearch: search == null || search.trim().isEmpty,
    );
  }

  void reset() {
    final defaultMySchedules = _resolveDefaultMySchedules(isBuild: false);
    state = SchedulesFilterState(
      mySchedules: defaultMySchedules,
      defaultMySchedules: defaultMySchedules,
    );
  }
}

/// Provider managing active filter criteria and pagination for Posyandu Schedules.
final schedulesFilterProvider =
    NotifierProvider<SchedulesFilterNotifier, SchedulesFilterState>(
      SchedulesFilterNotifier.new,
    );

/// FutureProvider that fetches paginated Posyandu Schedules from [PosyanduSchedulesRepository].
///
/// Watches [schedulesFilterProvider] and [clinicalEpochProvider] so clinical mutations
/// (visit create, update, commit) refresh the schedules list automatically.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`).
final schedulesListProvider = FutureProvider<PaginatedPosyanduSchedules>((
  ref,
) async {
  ref.watch(clinicalEpochProvider);
  final filter = ref.watch(schedulesFilterProvider);
  final repository = ref.watch(posyanduSchedulesRepositoryProvider);

  return repository.getSchedules(
    page: filter.page,
    pageSize: filter.pageSize,
    status: filter.status,
    mySchedules: filter.mySchedules,
    facilityId: filter.facilityId,
    search: filter.search,
  );
}, retry: (retryCount, error) => null);

/// Fetches all active Posyandu facilities sorted alphabetically by name.
///
/// Queries `GET /api/v1/facilities?type=POSYANDU&pageSize=1000`.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`).
final posyanduFacilitiesProvider = FutureProvider.autoDispose<List<Facility>>((
  ref,
) async {
  final repository = ref.watch(facilityRepositoryProvider);
  final response = await repository.getFacilities(
    type: FacilityType.posyandu,
    pageSize: 1000,
  );
  final sorted = response.items.where((f) => f.active).toList();
  sorted.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return sorted;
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

/// Filters the schedule detail's eligible children roster client-side by service status and search query.
List<EligibleChild> filterEligibleChildren({
  required List<EligibleChild> children,
  required EligibleChildrenRosterStatusFilter statusFilter,
  required String searchQuery,
}) {
  final normalizedQuery = searchQuery.trim().toLowerCase();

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
