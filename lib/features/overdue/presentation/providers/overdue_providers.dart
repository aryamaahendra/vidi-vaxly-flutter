import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/repositories/overdue_repository.dart';

/// Immutable query filter state for the overdue outreach roster.
class OverdueFilterState {
  const OverdueFilterState({
    this.page = 1,
    this.pageSize = 15,
    this.search,
    this.facilityId,
    this.wilayahId,
    this.vaccineName,
    this.overdueRange,
    this.sex,
    this.asOf,
  });

  final int page;
  final int pageSize;
  final String? search;
  final String? facilityId;
  final String? wilayahId;
  final String? vaccineName;
  final OverdueRange? overdueRange;
  final ChildSex? sex;
  final DateTime? asOf;

  OverdueFilterState copyWith({
    int? page,
    int? pageSize,
    String? search,
    bool clearSearch = false,
    String? facilityId,
    bool clearFacilityId = false,
    String? wilayahId,
    bool clearWilayahId = false,
    String? vaccineName,
    bool clearVaccineName = false,
    OverdueRange? overdueRange,
    bool clearOverdueRange = false,
    ChildSex? sex,
    bool clearSex = false,
    DateTime? asOf,
    bool clearAsOf = false,
  }) {
    return OverdueFilterState(
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      search: clearSearch ? null : (search ?? this.search),
      facilityId: clearFacilityId ? null : (facilityId ?? this.facilityId),
      wilayahId: clearWilayahId ? null : (wilayahId ?? this.wilayahId),
      vaccineName: clearVaccineName ? null : (vaccineName ?? this.vaccineName),
      overdueRange: clearOverdueRange
          ? null
          : (overdueRange ?? this.overdueRange),
      sex: clearSex ? null : (sex ?? this.sex),
      asOf: clearAsOf ? null : (asOf ?? this.asOf),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverdueFilterState &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          search == other.search &&
          facilityId == other.facilityId &&
          wilayahId == other.wilayahId &&
          vaccineName == other.vaccineName &&
          overdueRange == other.overdueRange &&
          sex == other.sex &&
          asOf == other.asOf;

  @override
  int get hashCode => Object.hash(
    page,
    pageSize,
    search,
    facilityId,
    wilayahId,
    vaccineName,
    overdueRange,
    sex,
    asOf,
  );
}

/// Manages filter and pagination state for the overdue list.
///
/// Every filter or search change MUST reset `page` to 1.
class OverdueFilterNotifier extends Notifier<OverdueFilterState> {
  @override
  OverdueFilterState build() => const OverdueFilterState();

  void setPage(int page) {
    if (page == state.page) return;
    state = state.copyWith(page: page);
  }

  void setPageSize(int pageSize) {
    if (pageSize == state.pageSize) return;
    state = state.copyWith(page: 1, pageSize: pageSize);
  }

  void setSearch(String? search) {
    state = state.copyWith(
      page: 1,
      search: search,
      clearSearch: search == null || search.trim().isEmpty,
    );
  }

  void setFacilityId(String? facilityId) {
    state = state.copyWith(
      page: 1,
      facilityId: facilityId,
      clearFacilityId: facilityId == null || facilityId.trim().isEmpty,
    );
  }

  void setWilayahId(String? wilayahId) {
    state = state.copyWith(
      page: 1,
      wilayahId: wilayahId,
      clearWilayahId: wilayahId == null || wilayahId.trim().isEmpty,
    );
  }

  void setVaccineName(String? vaccineName) {
    state = state.copyWith(
      page: 1,
      vaccineName: vaccineName,
      clearVaccineName: vaccineName == null || vaccineName.trim().isEmpty,
    );
  }

  void setOverdueRange(OverdueRange? range) {
    state = state.copyWith(
      page: 1,
      overdueRange: range,
      clearOverdueRange: range == null,
    );
  }

  void setSex(ChildSex? sex) {
    state = state.copyWith(page: 1, sex: sex, clearSex: sex == null);
  }

  void setAsOf(DateTime? asOf) {
    state = state.copyWith(page: 1, asOf: asOf, clearAsOf: asOf == null);
  }

  void reset() {
    state = const OverdueFilterState();
  }
}

/// Provider managing the active filter criteria and pagination for overdue outreach.
final overdueFilterProvider =
    NotifierProvider<OverdueFilterNotifier, OverdueFilterState>(
      OverdueFilterNotifier.new,
    );

/// FutureProvider that fetches the overdue outreach roster from [OverdueRepository].
///
/// Watches [overdueFilterProvider] and [clinicalEpochProvider] so clinical mutations
/// automatically refresh the overdue list without cross-feature coupling.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`).
final overdueListProvider = FutureProvider<OverdueListResponse>((ref) async {
  ref.watch(clinicalEpochProvider);
  final filter = ref.watch(overdueFilterProvider);
  final repository = ref.watch(overdueRepositoryProvider);

  return repository.getOverdue(
    page: filter.page,
    pageSize: filter.pageSize,
    search: filter.search,
    facilityId: filter.facilityId,
    wilayahId: filter.wilayahId,
    vaccineName: filter.vaccineName,
    overdueRange: filter.overdueRange,
    sex: filter.sex,
    asOf: filter.asOf,
  );
}, retry: (retryCount, error) => null);
