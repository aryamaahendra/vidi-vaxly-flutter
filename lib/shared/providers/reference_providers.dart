import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../models/catalogs.dart';
import '../models/facility.dart';
import '../models/immunization_status.dart';
import '../models/user.dart';
import '../models/wilayah.dart';
import '../repositories/catalogs_repository.dart';
import '../repositories/facility_repository.dart';
import '../repositories/immunization_status_repository.dart';
import '../repositories/wilayah_repository.dart';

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

// =============================================================================
// 4-Tier Cascading Wilayah Selection State & Controller
// =============================================================================

/// State holding 4-level cascading Wilayah selections and options.
class WilayahCascadeState {
  const WilayahCascadeState({
    this.selectedProvinsi,
    this.selectedKabupatenKota,
    this.selectedKecamatan,
    this.selectedDesaKelurahan,
    this.provinsiList = const [],
    this.kabupatenKotaList = const [],
    this.kecamatanList = const [],
    this.desaKelurahanList = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final Wilayah? selectedProvinsi;
  final Wilayah? selectedKabupatenKota;
  final Wilayah? selectedKecamatan;
  final Wilayah? selectedDesaKelurahan;

  final List<Wilayah> provinsiList;
  final List<Wilayah> kabupatenKotaList;
  final List<Wilayah> kecamatanList;
  final List<Wilayah> desaKelurahanList;

  final bool isLoading;
  final String? errorMessage;

  /// Whether a valid leaf-level `DESA_KELURAHAN` has been selected.
  bool get isComplete => selectedDesaKelurahan != null;

  /// Selected leaf-level `DESA_KELURAHAN` id, required for child registration.
  String? get leafWilayahId => selectedDesaKelurahan?.id;

  WilayahCascadeState copyWith({
    Wilayah? selectedProvinsi,
    bool clearProvinsi = false,
    Wilayah? selectedKabupatenKota,
    bool clearKabupatenKota = false,
    Wilayah? selectedKecamatan,
    bool clearKecamatan = false,
    Wilayah? selectedDesaKelurahan,
    bool clearDesaKelurahan = false,
    List<Wilayah>? provinsiList,
    List<Wilayah>? kabupatenKotaList,
    List<Wilayah>? kecamatanList,
    List<Wilayah>? desaKelurahanList,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return WilayahCascadeState(
      selectedProvinsi: clearProvinsi
          ? null
          : (selectedProvinsi ?? this.selectedProvinsi),
      selectedKabupatenKota: clearKabupatenKota
          ? null
          : (selectedKabupatenKota ?? this.selectedKabupatenKota),
      selectedKecamatan: clearKecamatan
          ? null
          : (selectedKecamatan ?? this.selectedKecamatan),
      selectedDesaKelurahan: clearDesaKelurahan
          ? null
          : (selectedDesaKelurahan ?? this.selectedDesaKelurahan),
      provinsiList: provinsiList ?? this.provinsiList,
      kabupatenKotaList: kabupatenKotaList ?? this.kabupatenKotaList,
      kecamatanList: kecamatanList ?? this.kecamatanList,
      desaKelurahanList: desaKelurahanList ?? this.desaKelurahanList,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Controller managing 4-level cascading Wilayah selection and ancestor resolution.
class WilayahCascadeController extends Notifier<WilayahCascadeState> {
  @override
  WilayahCascadeState build() {
    // Initial state: load top-level Provinsi list
    Future.microtask(loadProvinsiList);
    return const WilayahCascadeState(isLoading: true);
  }

  WilayahRepository get _repository => ref.read(wilayahRepositoryProvider);

  /// Loads top-level Provinsi options.
  Future<void> loadProvinsiList() async {
    try {
      state = state.copyWith(isLoading: true, clearError: true);
      final res = await _repository.getWilayah(
        level: WilayahLevel.provinsi,
        pageSize: 1000,
      );
      state = state.copyWith(provinsiList: res.items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Selects a [WilayahLevel.provinsi] and resets subordinate tiers.
  Future<void> selectProvinsi(Wilayah? provinsi) async {
    if (provinsi == null) {
      state = state.copyWith(
        clearProvinsi: true,
        clearKabupatenKota: true,
        clearKecamatan: true,
        clearDesaKelurahan: true,
        kabupatenKotaList: const [],
        kecamatanList: const [],
        desaKelurahanList: const [],
      );
      return;
    }

    state = state.copyWith(
      selectedProvinsi: provinsi,
      clearKabupatenKota: true,
      clearKecamatan: true,
      clearDesaKelurahan: true,
      kabupatenKotaList: const [],
      kecamatanList: const [],
      desaKelurahanList: const [],
      isLoading: true,
      clearError: true,
    );

    try {
      final res = await _repository.getWilayah(
        level: WilayahLevel.kabupatenKota,
        parentId: provinsi.id,
        pageSize: 1000,
      );
      state = state.copyWith(kabupatenKotaList: res.items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Selects a [WilayahLevel.kabupatenKota] and resets subordinate tiers.
  Future<void> selectKabupatenKota(Wilayah? kabKota) async {
    if (kabKota == null) {
      state = state.copyWith(
        clearKabupatenKota: true,
        clearKecamatan: true,
        clearDesaKelurahan: true,
        kecamatanList: const [],
        desaKelurahanList: const [],
      );
      return;
    }

    state = state.copyWith(
      selectedKabupatenKota: kabKota,
      clearKecamatan: true,
      clearDesaKelurahan: true,
      kecamatanList: const [],
      desaKelurahanList: const [],
      isLoading: true,
      clearError: true,
    );

    try {
      final res = await _repository.getWilayah(
        level: WilayahLevel.kecamatan,
        parentId: kabKota.id,
        pageSize: 1000,
      );
      state = state.copyWith(kecamatanList: res.items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Selects a [WilayahLevel.kecamatan] and resets subordinate tier.
  Future<void> selectKecamatan(Wilayah? kecamatan) async {
    if (kecamatan == null) {
      state = state.copyWith(
        clearKecamatan: true,
        clearDesaKelurahan: true,
        desaKelurahanList: const [],
      );
      return;
    }

    state = state.copyWith(
      selectedKecamatan: kecamatan,
      clearDesaKelurahan: true,
      desaKelurahanList: const [],
      isLoading: true,
      clearError: true,
    );

    try {
      final res = await _repository.getWilayah(
        level: WilayahLevel.desaKelurahan,
        parentId: kecamatan.id,
        pageSize: 1000,
      );
      state = state.copyWith(desaKelurahanList: res.items, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Selects the final leaf-level [WilayahLevel.desaKelurahan].
  void selectDesaKelurahan(Wilayah? desaKelurahan) {
    if (desaKelurahan == null) {
      state = state.copyWith(clearDesaKelurahan: true);
      return;
    }
    state = state.copyWith(selectedDesaKelurahan: desaKelurahan);
  }

  /// Pre-fills all 4 levels from a known target Wilayah (e.g. `DESA_KELURAHAN` or `KECAMATAN`).
  ///
  /// Resolves ancestor chains via `V1WilayahResponse.parent` and populates sibling options
  /// at each tier per ADR 0002 and OpenAPI v1.1.0 using `code` (falling back to `name`).
  /// Never queries `GET /api/v1/wilayah?search=<uuid>` when `searchCode` or `searchName` is present.
  Future<void> prefillFromWilayahId(
    String? wilayahId, {
    String? searchCode,
    String? searchName,
    WilayahLevel? level = WilayahLevel.desaKelurahan,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final codeTerm = searchCode?.trim();
      final hasCode = codeTerm != null && codeTerm.isNotEmpty;
      final nameTerm = searchName?.trim();
      final hasName = nameTerm != null && nameTerm.isNotEmpty;
      final idTerm = wilayahId?.trim();
      final hasId = idTerm != null && idTerm.isNotEmpty;

      // Primary search term: prefer code, fallback to name.
      // Never send UUID as search when code or name is present.
      final String? primarySearch;
      if (hasCode) {
        primarySearch = codeTerm;
      } else if (hasName) {
        primarySearch = nameTerm;
      } else if (hasId) {
        primarySearch = idTerm;
      } else {
        primarySearch = null;
      }

      Wilayah? matched;

      if (primarySearch != null) {
        final res = await _repository.getWilayah(
          level: level,
          search: primarySearch,
          pageSize: 1000,
        );

        matched = _findMatchingWilayah(
          res.items,
          wilayahId: idTerm,
          code: codeTerm,
          name: nameTerm,
        );

        // Fallback: if searchCode was used and didn't match, try searchName if available
        if (matched == null && hasCode && hasName && codeTerm != nameTerm) {
          final nameRes = await _repository.getWilayah(
            level: level,
            search: nameTerm,
            pageSize: 1000,
          );
          matched = _findMatchingWilayah(
            nameRes.items,
            wilayahId: idTerm,
            code: codeTerm,
            name: nameTerm,
          );
        }

        // Fallback: search without level constraint if level was specified and didn't match
        if (matched == null && level != null) {
          final unconstrainedRes = await _repository.getWilayah(
            search: primarySearch,
            pageSize: 1000,
          );
          matched = _findMatchingWilayah(
            unconstrainedRes.items,
            wilayahId: idTerm,
            code: codeTerm,
            name: nameTerm,
          );

          if (matched == null && hasCode && hasName && codeTerm != nameTerm) {
            final unconstrainedNameRes = await _repository.getWilayah(
              search: nameTerm,
              pageSize: 1000,
            );
            matched = _findMatchingWilayah(
              unconstrainedNameRes.items,
              wilayahId: idTerm,
              code: codeTerm,
              name: nameTerm,
            );
          }
        }
      }

      if (matched == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage:
              'Wilayah ${nameTerm ?? codeTerm ?? idTerm ?? ''} not found',
        );
        return;
      }

      await prefillFromWilayah(matched);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Wilayah? _findMatchingWilayah(
    List<Wilayah> items, {
    String? wilayahId,
    String? code,
    String? name,
  }) {
    if (items.isEmpty) return null;

    if (wilayahId != null && wilayahId.isNotEmpty) {
      final byId = items.where((w) => w.id == wilayahId).firstOrNull;
      if (byId != null) return byId;
    }

    if (code != null && code.isNotEmpty) {
      final byCode = items
          .where((w) => w.code.trim().toLowerCase() == code.toLowerCase())
          .firstOrNull;
      if (byCode != null) return byCode;
    }

    if (name != null && name.isNotEmpty) {
      final byName = items
          .where((w) => w.name.trim().toLowerCase() == name.toLowerCase())
          .firstOrNull;
      if (byName != null) return byName;
    }

    return null;
  }

  /// Pre-fills all levels from a known [Wilayah] instance by traversing its `.parent` chain.
  Future<void> prefillFromWilayah(Wilayah target) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // Collect ancestors from target.parent chain
      // Structure: target (e.g. Desa) -> parent (Kec) -> parent (Kab/Kota) -> parent (Prov)
      Wilayah? desa;
      WilayahParent? kecParent;
      WilayahParent? kabKotaParent;
      WilayahParent? provParent;

      switch (target.level) {
        case WilayahLevel.desaKelurahan:
          desa = target;
          kecParent = target.parent;
          kabKotaParent = kecParent?.parent;
          provParent = kabKotaParent?.parent;
        case WilayahLevel.kecamatan:
          kecParent = WilayahParent(
            id: target.id,
            name: target.name,
            level: WilayahLevel.kecamatan,
            parentId: target.parentId,
            parent: target.parent,
          );
          kabKotaParent = target.parent;
          provParent = kabKotaParent?.parent;
        case WilayahLevel.kabupatenKota:
          kabKotaParent = WilayahParent(
            id: target.id,
            name: target.name,
            level: WilayahLevel.kabupatenKota,
            parentId: target.parentId,
            parent: target.parent,
          );
          provParent = target.parent;
        case WilayahLevel.provinsi:
          provParent = WilayahParent(
            id: target.id,
            name: target.name,
            level: WilayahLevel.provinsi,
          );
      }

      // Fetch provinsi list
      final provRes = await _repository.getWilayah(
        level: WilayahLevel.provinsi,
        pageSize: 1000,
      );
      final provinsiList = provRes.items;
      final selectedProv = provParent != null
          ? provinsiList.where((p) => p.id == provParent!.id).firstOrNull ??
                Wilayah(
                  id: provParent.id,
                  level: WilayahLevel.provinsi,
                  code: '',
                  name: provParent.name,
                )
          : null;

      // Fetch kab/kota list
      List<Wilayah> kabKotaList = const [];
      Wilayah? selectedKabKota;
      if (selectedProv != null) {
        final kabRes = await _repository.getWilayah(
          level: WilayahLevel.kabupatenKota,
          parentId: selectedProv.id,
          pageSize: 1000,
        );
        kabKotaList = kabRes.items;
        if (kabKotaParent != null) {
          selectedKabKota =
              kabKotaList.where((k) => k.id == kabKotaParent!.id).firstOrNull ??
              Wilayah(
                id: kabKotaParent.id,
                level: WilayahLevel.kabupatenKota,
                code: '',
                name: kabKotaParent.name,
                parentId: selectedProv.id,
              );
        }
      }

      // Fetch kecamatan list
      List<Wilayah> kecList = const [];
      Wilayah? selectedKec;
      if (selectedKabKota != null) {
        final kecRes = await _repository.getWilayah(
          level: WilayahLevel.kecamatan,
          parentId: selectedKabKota.id,
          pageSize: 1000,
        );
        kecList = kecRes.items;
        if (kecParent != null) {
          selectedKec =
              kecList.where((k) => k.id == kecParent!.id).firstOrNull ??
              Wilayah(
                id: kecParent.id,
                level: WilayahLevel.kecamatan,
                code: '',
                name: kecParent.name,
                parentId: selectedKabKota.id,
              );
        }
      }

      // Fetch desa list
      List<Wilayah> desaList = const [];
      Wilayah? selectedDesa;
      if (selectedKec != null) {
        final desaRes = await _repository.getWilayah(
          level: WilayahLevel.desaKelurahan,
          parentId: selectedKec.id,
          pageSize: 1000,
        );
        desaList = desaRes.items;
        if (desa != null) {
          selectedDesa =
              desaList.where((d) => d.id == desa!.id).firstOrNull ?? desa;
        }
      }

      state = WilayahCascadeState(
        selectedProvinsi: selectedProv,
        selectedKabupatenKota: selectedKabKota,
        selectedKecamatan: selectedKec,
        selectedDesaKelurahan: selectedDesa,
        provinsiList: provinsiList,
        kabupatenKotaList: kabKotaList,
        kecamatanList: kecList,
        desaKelurahanList: desaList,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  /// Resets all selections to empty while retaining top-level provinsi list.
  void reset() {
    state = WilayahCascadeState(
      provinsiList: state.provinsiList,
      isLoading: false,
    );
  }
}

/// Provider family for managing cascading 4-level Wilayah picker state per scope.
final wilayahCascadeFamily = NotifierProvider.autoDispose
    .family<WilayahCascadeController, WilayahCascadeState, String>(
      (arg) => WilayahCascadeController(),
    );

/// Provider for managing cascading 4-level Wilayah picker state.
final wilayahCascadeProvider =
    NotifierProvider.autoDispose<WilayahCascadeController, WilayahCascadeState>(
      WilayahCascadeController.new,
    );
// =============================================================================
// Immunization Status Providers
// =============================================================================

/// Query parameters for computing live child immunization status.
class ImmunizationStatusQuery {
  const ImmunizationStatusQuery({required this.childId, this.asOf});

  final String childId;
  final DateTime? asOf;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImmunizationStatusQuery &&
          runtimeType == other.runtimeType &&
          childId == other.childId &&
          asOf == other.asOf;

  @override
  int get hashCode => Object.hash(childId, asOf);
}

/// Computes live immunization status for a child (`GET /api/v1/immunizations/status/{childId}`).
///
/// Supports optional [asOf] date anchor.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`) so network and validation
/// errors surface immediately.
final immunizationStatusProvider = FutureProvider.autoDispose
    .family<ImmunizationStatus, ImmunizationStatusQuery>((ref, query) async {
      final repository = ref.watch(immunizationStatusRepositoryProvider);
      return repository.getStatus(query.childId, asOf: query.asOf);
    }, retry: (retryCount, error) => null);
