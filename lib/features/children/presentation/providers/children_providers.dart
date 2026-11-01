import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../data/models/child_detail.dart';
import '../../data/models/child_guardian.dart';
import '../../data/models/child_registration_result.dart';
import '../../data/models/clinical_triage.dart';
import '../../data/models/create_child_request.dart';
import '../../data/models/paginated_children.dart';
import '../../data/models/update_child_request.dart';
import '../../data/repositories/children_repository.dart';

// =============================================================================
// Repository Provider
// =============================================================================

/// Provides [ChildrenRepository], switching to [MockChildrenRepository]
/// when [AppConfig.useMockAuth] is true.
final childrenRepositoryProvider = Provider<ChildrenRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockChildrenRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return ChildrenRepository(apiClient: apiClient);
});

// =============================================================================
// Children Filter & Pagination State
// =============================================================================

/// Query state parameters for paginated Children roster.
class ChildrenFilterState {
  const ChildrenFilterState({
    this.page = 1,
    this.pageSize = 15,
    this.search,
    this.sex,
    this.facilityId,
    this.wilayahId,
    this.immunizationStatus,
  });

  final int page;
  final int pageSize;
  final String? search;
  final ChildSex? sex;
  final String? facilityId;
  final String? wilayahId;
  final ChildOverallStatus? immunizationStatus;

  ChildrenFilterState copyWith({
    int? page,
    int? pageSize,
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    ChildOverallStatus? immunizationStatus,
    bool clearSearch = false,
    bool clearSex = false,
    bool clearFacilityId = false,
    bool clearWilayahId = false,
    bool clearImmunizationStatus = false,
  }) {
    return ChildrenFilterState(
      page: page ?? this.page,
      pageSize: pageSize ?? this.pageSize,
      search: clearSearch ? null : (search ?? this.search),
      sex: clearSex ? null : (sex ?? this.sex),
      facilityId: clearFacilityId ? null : (facilityId ?? this.facilityId),
      wilayahId: clearWilayahId ? null : (wilayahId ?? this.wilayahId),
      immunizationStatus: clearImmunizationStatus
          ? null
          : (immunizationStatus ?? this.immunizationStatus),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChildrenFilterState &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          search == other.search &&
          sex == other.sex &&
          facilityId == other.facilityId &&
          wilayahId == other.wilayahId &&
          immunizationStatus == other.immunizationStatus;

  @override
  int get hashCode => Object.hash(
    page,
    pageSize,
    search,
    sex,
    facilityId,
    wilayahId,
    immunizationStatus,
  );
}

/// Notifier managing filter & pagination criteria for the Children roster.
/// Resets [page] to 1 when any filter criterion changes.
class ChildrenFilterNotifier extends Notifier<ChildrenFilterState> {
  @override
  ChildrenFilterState build() => const ChildrenFilterState();

  void setSearch(String? search) {
    state = state.copyWith(
      page: 1,
      search: search,
      clearSearch: search == null,
    );
  }

  void setSex(ChildSex? sex) {
    state = state.copyWith(page: 1, sex: sex, clearSex: sex == null);
  }

  void setFacilityId(String? facilityId) {
    state = state.copyWith(
      page: 1,
      facilityId: facilityId,
      clearFacilityId: facilityId == null,
    );
  }

  void setWilayahId(String? wilayahId) {
    state = state.copyWith(
      page: 1,
      wilayahId: wilayahId,
      clearWilayahId: wilayahId == null,
    );
  }

  void setImmunizationStatus(ChildOverallStatus? status) {
    state = state.copyWith(
      page: 1,
      immunizationStatus: status,
      clearImmunizationStatus: status == null,
    );
  }

  void setPage(int page) {
    state = state.copyWith(page: page);
  }

  void reset() {
    state = const ChildrenFilterState();
  }
}

final childrenFilterProvider =
    NotifierProvider<ChildrenFilterNotifier, ChildrenFilterState>(
      ChildrenFilterNotifier.new,
    );

// =============================================================================
// Children Roster Provider
// =============================================================================

/// Paginated children roster future provider driven by [childrenFilterProvider].
/// Auto-retry disabled per Riverpod 3 standards (`retry: (retryCount, error) => null`).
final childrenRosterProvider = FutureProvider<PaginatedChildren>((ref) async {
  ref.watch(clinicalEpochProvider);
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch children roster when unauthenticated');
  }

  final filter = ref.watch(childrenFilterProvider);
  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getChildren(
    page: filter.page,
    pageSize: filter.pageSize,
    search: filter.search,
    sex: filter.sex,
    facilityId: filter.facilityId,
    wilayahId: filter.wilayahId,
    immunizationStatus: filter.immunizationStatus,
  );
}, retry: (retryCount, error) => null);

// =============================================================================
// Child Detail Provider
// =============================================================================

/// Child detail provider parametrized by child ID.
/// Auto-retry disabled per Riverpod 3 standards.
final childDetailProvider = FutureProvider.family<ChildDetail, String>((
  ref,
  id,
) async {
  ref.watch(clinicalEpochProvider);
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch child detail when unauthenticated');
  }

  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getChild(id);
}, retry: (retryCount, error) => null);

// =============================================================================
// KMS Card SVG Providers
// =============================================================================

/// Fetches Code 128 barcode SVG string for a child ID.
final childBarcodeSvgProvider = FutureProvider.family<String, String>((
  ref,
  id,
) async {
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch barcode SVG when unauthenticated');
  }

  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getCardBarcodeSvg(id);
}, retry: (retryCount, error) => null);

/// Fetches QR code SVG string for a child ID.
final childQrCodeSvgProvider = FutureProvider.family<String, String>((
  ref,
  id,
) async {
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch QR code SVG when unauthenticated');
  }

  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getCardQrCodeSvg(id);
}, retry: (retryCount, error) => null);

// =============================================================================
// Triage Lookup Provider & Sealed State
// =============================================================================

/// State outcome of a clinical triage lookup by Medical Record ID.
sealed class TriageLookupState {
  const TriageLookupState();
}

/// Initial or reset state before any lookup is executed.
final class TriageLookupIdle extends TriageLookupState {
  const TriageLookupIdle();
}

/// Lookup in progress.
final class TriageLookupLoading extends TriageLookupState {
  const TriageLookupLoading(this.medicalRecordId);
  final String medicalRecordId;
}

/// Scanned child resolved successfully with enriched triage summary.
final class TriageLookupFound extends TriageLookupState {
  const TriageLookupFound(this.triage);
  final ClinicalTriage triage;
}

/// Scanned Medical Record ID does not exist in registry (404).
final class TriageLookupNotFound extends TriageLookupState {
  const TriageLookupNotFound(this.medicalRecordId);
  final String medicalRecordId;
}

/// Network or server error occurred during triage lookup.
final class TriageLookupError extends TriageLookupState {
  const TriageLookupError({required this.message, this.medicalRecordId});

  final String message;
  final String? medicalRecordId;
}

/// Notifier executing and managing triage lookups by Medical Record ID.
class TriageLookupNotifier extends Notifier<TriageLookupState> {
  @override
  TriageLookupState build() => const TriageLookupIdle();

  /// Looks up clinical triage data for [medicalRecordId], normalizing input.
  Future<void> lookup(String medicalRecordId) async {
    final trimmed = medicalRecordId.trim().toUpperCase();
    if (trimmed.isEmpty) {
      state = const TriageLookupIdle();
      return;
    }

    state = TriageLookupLoading(trimmed);

    try {
      final repository = ref.read(childrenRepositoryProvider);
      final triage = await repository.lookupTriage(trimmed);

      if (triage == null) {
        state = TriageLookupNotFound(trimmed);
      } else {
        state = TriageLookupFound(triage);
      }
    } catch (e) {
      state = TriageLookupError(
        message: e.toString(),
        medicalRecordId: trimmed,
      );
    }
  }

  /// Resets state back to [TriageLookupIdle].
  void reset() {
    state = const TriageLookupIdle();
  }
}

final triageLookupProvider =
    NotifierProvider<TriageLookupNotifier, TriageLookupState>(
      TriageLookupNotifier.new,
    );

// =============================================================================
// Child Actions Controller (Create & Update)
// =============================================================================

/// Action controller for mutating child data (register / update)
/// and invalidating affected providers on success.
class ChildActionsController {
  ChildActionsController(this._ref);

  final Ref _ref;

  /// Registers a child, invalidating roster on success.
  Future<ChildRegistrationResult> registerChild(
    CreateChildRequest request,
  ) async {
    final repository = _ref.read(childrenRepositoryProvider);
    final result = await repository.createChild(request);

    if (result is ChildRegistrationSuccess) {
      _ref.invalidate(childrenRosterProvider);
    }

    return result;
  }

  /// Updates child demographics, invalidating roster & detail on success.
  Future<ChildDetail> updateChild(String id, UpdateChildRequest request) async {
    final repository = _ref.read(childrenRepositoryProvider);
    final updated = await repository.updateChild(id, request);

    _ref.invalidate(childDetailProvider(id));
    _ref.invalidate(childrenRosterProvider);

    return updated;
  }
}

final childActionsControllerProvider = Provider<ChildActionsController>((ref) {
  return ChildActionsController(ref);
});
