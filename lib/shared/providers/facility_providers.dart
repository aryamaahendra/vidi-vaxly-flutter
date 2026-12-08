import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../models/catalogs.dart';
import '../models/facility.dart';
import '../models/user.dart';
import '../repositories/facility_repository.dart';

// =============================================================================
// Facility Providers
// =============================================================================

/// Fetches health facilities assigned to the authenticated worker (`GET /api/v1/facilities/my`).
final myFacilitiesProvider = FutureProvider<List<Facility>>((ref) async {
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    return const [];
  }

  final repository = ref.watch(facilityRepositoryProvider);
  return repository.getMyFacilities();
}, retry: (retryCount, error) => null);

/// Query parameters for listing facilities.
class FacilityListQuery {
  const FacilityListQuery({
    this.page = 1,
    this.pageSize = 15,
    this.search,
    this.wilayahId,
    this.type,
    this.sortBy,
    this.sortOrder,
  });

  final int page;
  final int pageSize;
  final String? search;
  final String? wilayahId;
  final FacilityType? type;
  final String? sortBy;
  final String? sortOrder;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FacilityListQuery &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          search == other.search &&
          wilayahId == other.wilayahId &&
          type == other.type &&
          sortBy == other.sortBy &&
          sortOrder == other.sortOrder;

  @override
  int get hashCode =>
      Object.hash(page, pageSize, search, wilayahId, type, sortBy, sortOrder);
}

/// Fetches paginated health facilities (`GET /api/v1/facilities`).
final facilitiesProvider = FutureProvider.autoDispose
    .family<PaginatedList<Facility>, FacilityListQuery>((ref, query) async {
      final repository = ref.watch(facilityRepositoryProvider);
      return repository.getFacilities(
        page: query.page,
        pageSize: query.pageSize,
        search: query.search,
        wilayahId: query.wilayahId,
        type: query.type,
        sortBy: query.sortBy,
        sortOrder: query.sortOrder,
      );
    }, retry: (retryCount, error) => null);
