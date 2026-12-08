import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../models/catalogs.dart';
import '../repositories/catalogs_repository.dart';

// =============================================================================
// Reference Catalogs Provider (Session-cached)
// =============================================================================

/// Session-cached reference metadata catalogs (`Vaccine`s and `ReactionType`s).
///
/// Fetches `GET /api/v1/meta/catalogs` once per authenticated session.
/// Disables automatic Riverpod error retry (`retry: (retryCount, error) => null`)
/// so network errors surface immediately to UI with explicit retry controls.
/// Invalidates automatically upon user sign-out.
final catalogsProvider = FutureProvider<Catalogs>((ref) async {
  // Invalidate/react when session state changes (e.g. sign-out)
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch catalogs when unauthenticated');
  }

  final repository = ref.watch(catalogsRepositoryProvider);
  final rawCatalogs = await repository.getCatalogs();
  return rawCatalogs.activeOnly();
}, retry: (retryCount, error) => null);

// =============================================================================
// Vaccines & Reaction Types Paginated Providers
// =============================================================================

/// Query parameters for listing vaccines.
class VaccineListQuery {
  const VaccineListQuery({
    this.page = 1,
    this.pageSize = 50,
    this.search,
    this.sortBy,
    this.sortOrder,
  });

  final int page;
  final int pageSize;
  final String? search;
  final String? sortBy;
  final String? sortOrder;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VaccineListQuery &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          search == other.search &&
          sortBy == other.sortBy &&
          sortOrder == other.sortOrder;

  @override
  int get hashCode => Object.hash(page, pageSize, search, sortBy, sortOrder);
}

/// Fetches paginated vaccines via `GET /api/v1/vaccines`.
final vaccinesProvider = FutureProvider.autoDispose
    .family<PaginatedList<Vaccine>, VaccineListQuery>((ref, query) async {
      final repository = ref.watch(catalogsRepositoryProvider);
      return repository.getVaccines(
        page: query.page,
        pageSize: query.pageSize,
        search: query.search,
        sortBy: query.sortBy,
        sortOrder: query.sortOrder,
      );
    }, retry: (retryCount, error) => null);

/// Query parameters for listing reaction types.
class ReactionTypeListQuery {
  const ReactionTypeListQuery({
    this.page = 1,
    this.pageSize = 15,
    this.search,
    this.sortBy,
    this.sortOrder,
  });

  final int page;
  final int pageSize;
  final String? search;
  final String? sortBy;
  final String? sortOrder;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReactionTypeListQuery &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          search == other.search &&
          sortBy == other.sortBy &&
          sortOrder == other.sortOrder;

  @override
  int get hashCode => Object.hash(page, pageSize, search, sortBy, sortOrder);
}

/// Fetches paginated reaction types via `GET /api/v1/reaction-types`.
final reactionTypesProvider = FutureProvider.autoDispose
    .family<PaginatedList<ReactionType>, ReactionTypeListQuery>((
      ref,
      query,
    ) async {
      final repository = ref.watch(catalogsRepositoryProvider);
      return repository.getReactionTypes(
        page: query.page,
        pageSize: query.pageSize,
        search: query.search,
        sortBy: query.sortBy,
        sortOrder: query.sortOrder,
      );
    }, retry: (retryCount, error) => null);
