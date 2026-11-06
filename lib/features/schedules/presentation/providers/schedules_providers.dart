import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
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
  });

  final int page;
  final int pageSize;
  final PosyanduScheduleStatus? status;
  final bool? mySchedules;
  final String? facilityId;
  final String? search;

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
  }) {
    return SchedulesFilterState(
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
          search == other.search;

  @override
  int get hashCode =>
      Object.hash(page, pageSize, status, mySchedules, facilityId, search);
}

/// Manages filter and pagination state for Posyandu Schedules.
///
/// Role defaults:
/// `STAFF` -> `mySchedules = true`
/// `ADMIN` -> `mySchedules = false`
/// Every filter mutation resets `page` to 1.
class SchedulesFilterNotifier extends Notifier<SchedulesFilterState> {
  @override
  SchedulesFilterState build() {
    final session = ref.watch(sessionProvider);
    final isStaff = switch (session) {
      SessionAuthenticated(:final user) => user.role == UserRole.staff,
      _ => true,
    };

    return SchedulesFilterState(mySchedules: isStaff);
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
    final session = ref.read(sessionProvider);
    final isStaff = switch (session) {
      SessionAuthenticated(:final user) => user.role == UserRole.staff,
      _ => true,
    };
    state = SchedulesFilterState(mySchedules: isStaff);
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
