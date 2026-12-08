import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/catalogs.dart';
import '../models/wilayah.dart';
import '../repositories/wilayah_repository.dart';

// =============================================================================
// Wilayah Query Parameters & Level Providers
// =============================================================================

/// Query parameters for listing Wilayah records.
class WilayahQuery {
  const WilayahQuery({
    this.page = 1,
    this.pageSize = 15,
    this.level,
    this.parentId,
    this.search,
  });

  final int page;
  final int pageSize;
  final WilayahLevel? level;
  final String? parentId;
  final String? search;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WilayahQuery &&
          runtimeType == other.runtimeType &&
          page == other.page &&
          pageSize == other.pageSize &&
          level == other.level &&
          parentId == other.parentId &&
          search == other.search;

  @override
  int get hashCode => Object.hash(page, pageSize, level, parentId, search);
}

/// Fetches paginated Wilayah options for a specific level or parent (`GET /api/v1/wilayah`).
final wilayahListProvider = FutureProvider.autoDispose
    .family<PaginatedList<Wilayah>, WilayahQuery>((ref, query) async {
      final repository = ref.watch(wilayahRepositoryProvider);
      return repository.getWilayah(
        page: query.page,
        pageSize: query.pageSize,
        level: query.level,
        parentId: query.parentId,
        search: query.search,
      );
    }, retry: (retryCount, error) => null);
