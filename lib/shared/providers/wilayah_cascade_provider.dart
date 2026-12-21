import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../models/wilayah.dart';
import '../repositories/wilayah_repository.dart';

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
    this.loadingLevels = const {},
    this.levelErrors = const {},
    this.loadedLevels = const {},
    this.error,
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
  final Set<WilayahLevel> loadingLevels;
  final Map<WilayahLevel, Object> levelErrors;
  final Set<WilayahLevel> loadedLevels;
  final Object? error;

  /// Raw error string retained for backward-compatible inspection in tests.
  String? get errorMessage => error?.toString();

  bool isLevelLoading(WilayahLevel level) => loadingLevels.contains(level);
  Object? errorForLevel(WilayahLevel level) => levelErrors[level];
  bool isLevelLoaded(WilayahLevel level) => loadedLevels.contains(level);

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
    Set<WilayahLevel>? loadingLevels,
    Map<WilayahLevel, Object>? levelErrors,
    Set<WilayahLevel>? loadedLevels,
    Object? error,
    bool clearError = false,
  }) {
    final nextLoadingLevels = loadingLevels ?? this.loadingLevels;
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
      isLoading: isLoading ?? nextLoadingLevels.isNotEmpty,
      loadingLevels: nextLoadingLevels,
      levelErrors: levelErrors ?? this.levelErrors,
      loadedLevels: loadedLevels ?? this.loadedLevels,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// Controller managing 4-level cascading Wilayah selection and ancestor resolution.
class WilayahCascadeController extends Notifier<WilayahCascadeState> {
  // Monotonic tokens prevent older in-flight responses from overwriting newer selections.
  int _provinsiToken = 0;
  int _kabKotaToken = 0;
  int _kecamatanToken = 0;
  int _desaToken = 0;
  int _prefillToken = 0;
  bool _provinsiLoadInitiated = false;

  @override
  WilayahCascadeState build() {
    // Initial state: load top-level Provinsi list unless a caller already started it.
    Future.microtask(() {
      if (ref.mounted && !_provinsiLoadInitiated) {
        loadProvinsiList();
      }
    });
    return const WilayahCascadeState(
      isLoading: true,
      loadingLevels: {WilayahLevel.provinsi},
    );
  }

  WilayahRepository get _repository => ref.read(wilayahRepositoryProvider);

  /// Retries loading options for the specified [level].
  Future<void> retryLevel(WilayahLevel level) async {
    switch (level) {
      case WilayahLevel.provinsi:
        await loadProvinsiList();
      case WilayahLevel.kabupatenKota:
        if (state.selectedProvinsi != null) {
          await selectProvinsi(state.selectedProvinsi);
        }
      case WilayahLevel.kecamatan:
        if (state.selectedKabupatenKota != null) {
          await selectKabupatenKota(state.selectedKabupatenKota);
        }
      case WilayahLevel.desaKelurahan:
        if (state.selectedKecamatan != null) {
          await selectKecamatan(state.selectedKecamatan);
        }
    }
  }

  /// Loads top-level Provinsi options.
  Future<void> loadProvinsiList() async {
    _provinsiLoadInitiated = true;
    final token = ++_provinsiToken;
    try {
      final nextLoading = {...state.loadingLevels, WilayahLevel.provinsi};
      final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..remove(WilayahLevel.provinsi);
      state = state.copyWith(
        isLoading: true,
        loadingLevels: nextLoading,
        levelErrors: nextErrors,
        clearError: true,
      );
      final res = await _repository.getWilayah(
        level: WilayahLevel.provinsi,
        pageSize: 1000,
      );
      if (!ref.mounted || token != _provinsiToken) return;
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.provinsi);
      final doneLoaded = {...state.loadedLevels, WilayahLevel.provinsi};
      state = state.copyWith(
        provinsiList: res.items,
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        loadedLevels: doneLoaded,
      );
    } catch (e) {
      if (!ref.mounted || token != _provinsiToken) return;
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.provinsi);
      final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..[WilayahLevel.provinsi] = e;
      state = state.copyWith(
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        levelErrors: nextErrors,
        error: e,
      );
    }
  }

  /// Selects a [WilayahLevel.provinsi] and resets subordinate tiers.
  Future<void> selectProvinsi(Wilayah? provinsi) async {
    // Invalidate subordinate in-flight requests whenever parent changes.
    final token = ++_kabKotaToken;
    ++_kecamatanToken;
    ++_desaToken;
    ++_prefillToken;

    if (provinsi == null) {
      final nextLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..removeAll(const [
          WilayahLevel.kabupatenKota,
          WilayahLevel.kecamatan,
          WilayahLevel.desaKelurahan,
        ]);
      final nextLoaded = Set<WilayahLevel>.from(state.loadedLevels)
        ..removeAll(const [
          WilayahLevel.kabupatenKota,
          WilayahLevel.kecamatan,
          WilayahLevel.desaKelurahan,
        ]);
      final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..remove(WilayahLevel.kabupatenKota)
        ..remove(WilayahLevel.kecamatan)
        ..remove(WilayahLevel.desaKelurahan);
      state = state.copyWith(
        clearProvinsi: true,
        clearKabupatenKota: true,
        clearKecamatan: true,
        clearDesaKelurahan: true,
        kabupatenKotaList: const [],
        kecamatanList: const [],
        desaKelurahanList: const [],
        loadingLevels: nextLoading,
        loadedLevels: nextLoaded,
        levelErrors: nextErrors,
        clearError: true,
      );
      return;
    }

    final nextLoading = {...state.loadingLevels, WilayahLevel.kabupatenKota}
      ..removeAll(const [WilayahLevel.kecamatan, WilayahLevel.desaKelurahan]);
    final nextLoaded = Set<WilayahLevel>.from(state.loadedLevels)
      ..removeAll(const [
        WilayahLevel.kabupatenKota,
        WilayahLevel.kecamatan,
        WilayahLevel.desaKelurahan,
      ]);
    final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
      ..remove(WilayahLevel.kabupatenKota)
      ..remove(WilayahLevel.kecamatan)
      ..remove(WilayahLevel.desaKelurahan);

    state = state.copyWith(
      selectedProvinsi: provinsi,
      clearKabupatenKota: true,
      clearKecamatan: true,
      clearDesaKelurahan: true,
      kabupatenKotaList: const [],
      kecamatanList: const [],
      desaKelurahanList: const [],
      isLoading: true,
      loadingLevels: nextLoading,
      loadedLevels: nextLoaded,
      levelErrors: nextErrors,
      clearError: true,
    );

    try {
      final res = await _repository.getWilayah(
        level: WilayahLevel.kabupatenKota,
        parentId: provinsi.id,
        pageSize: 1000,
      );
      if (!ref.mounted ||
          token != _kabKotaToken ||
          state.selectedProvinsi?.id != provinsi.id) {
        return;
      }
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.kabupatenKota);
      final doneLoaded = {...state.loadedLevels, WilayahLevel.kabupatenKota};
      state = state.copyWith(
        kabupatenKotaList: res.items,
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        loadedLevels: doneLoaded,
      );
    } catch (e) {
      if (!ref.mounted ||
          token != _kabKotaToken ||
          state.selectedProvinsi?.id != provinsi.id) {
        return;
      }
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.kabupatenKota);
      final errMap = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..[WilayahLevel.kabupatenKota] = e;
      state = state.copyWith(
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        levelErrors: errMap,
        error: e,
      );
    }
  }

  /// Selects a [WilayahLevel.kabupatenKota] and resets subordinate tiers.
  Future<void> selectKabupatenKota(Wilayah? kabKota) async {
    final token = ++_kecamatanToken;
    ++_desaToken;
    ++_prefillToken;

    if (kabKota == null) {
      final nextLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..removeAll(const [WilayahLevel.kecamatan, WilayahLevel.desaKelurahan]);
      final nextLoaded = Set<WilayahLevel>.from(state.loadedLevels)
        ..removeAll(const [WilayahLevel.kecamatan, WilayahLevel.desaKelurahan]);
      final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..remove(WilayahLevel.kecamatan)
        ..remove(WilayahLevel.desaKelurahan);
      state = state.copyWith(
        clearKabupatenKota: true,
        clearKecamatan: true,
        clearDesaKelurahan: true,
        kecamatanList: const [],
        desaKelurahanList: const [],
        loadingLevels: nextLoading,
        loadedLevels: nextLoaded,
        levelErrors: nextErrors,
        clearError: true,
      );
      return;
    }

    final nextLoading = {...state.loadingLevels, WilayahLevel.kecamatan}
      ..remove(WilayahLevel.desaKelurahan);
    final nextLoaded = Set<WilayahLevel>.from(state.loadedLevels)
      ..removeAll(const [WilayahLevel.kecamatan, WilayahLevel.desaKelurahan]);
    final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
      ..remove(WilayahLevel.kecamatan)
      ..remove(WilayahLevel.desaKelurahan);

    state = state.copyWith(
      selectedKabupatenKota: kabKota,
      clearKecamatan: true,
      clearDesaKelurahan: true,
      kecamatanList: const [],
      desaKelurahanList: const [],
      isLoading: true,
      loadingLevels: nextLoading,
      loadedLevels: nextLoaded,
      levelErrors: nextErrors,
      clearError: true,
    );

    try {
      final res = await _repository.getWilayah(
        level: WilayahLevel.kecamatan,
        parentId: kabKota.id,
        pageSize: 1000,
      );
      if (!ref.mounted ||
          token != _kecamatanToken ||
          state.selectedKabupatenKota?.id != kabKota.id) {
        return;
      }
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.kecamatan);
      final doneLoaded = {...state.loadedLevels, WilayahLevel.kecamatan};
      state = state.copyWith(
        kecamatanList: res.items,
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        loadedLevels: doneLoaded,
      );
    } catch (e) {
      if (!ref.mounted ||
          token != _kecamatanToken ||
          state.selectedKabupatenKota?.id != kabKota.id) {
        return;
      }
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.kecamatan);
      final errMap = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..[WilayahLevel.kecamatan] = e;
      state = state.copyWith(
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        levelErrors: errMap,
        error: e,
      );
    }
  }

  /// Selects a [WilayahLevel.kecamatan] and resets subordinate tier.
  Future<void> selectKecamatan(Wilayah? kecamatan) async {
    final token = ++_desaToken;
    ++_prefillToken;

    if (kecamatan == null) {
      final nextLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.desaKelurahan);
      final nextLoaded = Set<WilayahLevel>.from(state.loadedLevels)
        ..remove(WilayahLevel.desaKelurahan);
      final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..remove(WilayahLevel.desaKelurahan);
      state = state.copyWith(
        clearKecamatan: true,
        clearDesaKelurahan: true,
        desaKelurahanList: const [],
        loadingLevels: nextLoading,
        loadedLevels: nextLoaded,
        levelErrors: nextErrors,
        clearError: true,
      );
      return;
    }

    final nextLoading = {...state.loadingLevels, WilayahLevel.desaKelurahan};
    final nextLoaded = Set<WilayahLevel>.from(state.loadedLevels)
      ..remove(WilayahLevel.desaKelurahan);
    final nextErrors = Map<WilayahLevel, Object>.from(state.levelErrors)
      ..remove(WilayahLevel.desaKelurahan);

    state = state.copyWith(
      selectedKecamatan: kecamatan,
      clearDesaKelurahan: true,
      desaKelurahanList: const [],
      isLoading: true,
      loadingLevels: nextLoading,
      loadedLevels: nextLoaded,
      levelErrors: nextErrors,
      clearError: true,
    );

    try {
      final res = await _repository.getWilayah(
        level: WilayahLevel.desaKelurahan,
        parentId: kecamatan.id,
        pageSize: 1000,
      );
      if (!ref.mounted ||
          token != _desaToken ||
          state.selectedKecamatan?.id != kecamatan.id) {
        return;
      }
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.desaKelurahan);
      final doneLoaded = {...state.loadedLevels, WilayahLevel.desaKelurahan};
      state = state.copyWith(
        desaKelurahanList: res.items,
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        loadedLevels: doneLoaded,
      );
    } catch (e) {
      if (!ref.mounted ||
          token != _desaToken ||
          state.selectedKecamatan?.id != kecamatan.id) {
        return;
      }
      final doneLoading = Set<WilayahLevel>.from(state.loadingLevels)
        ..remove(WilayahLevel.desaKelurahan);
      final errMap = Map<WilayahLevel, Object>.from(state.levelErrors)
        ..[WilayahLevel.desaKelurahan] = e;
      state = state.copyWith(
        isLoading: doneLoading.isNotEmpty,
        loadingLevels: doneLoading,
        levelErrors: errMap,
        error: e,
      );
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
          error: const AppException(
            'Wilayah not found',
            code: AppErrorCode.notFound,
          ),
        );
        return;
      }

      await prefillFromWilayah(matched);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e);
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
    final token = ++_prefillToken;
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

      if (!ref.mounted || token != _prefillToken) return;
      final loadedLevels = <WilayahLevel>{
        WilayahLevel.provinsi,
        if (selectedProv != null) WilayahLevel.kabupatenKota,
        if (selectedKabKota != null) WilayahLevel.kecamatan,
        if (selectedKec != null) WilayahLevel.desaKelurahan,
      };
      state = WilayahCascadeState(
        selectedProvinsi: selectedProv,
        selectedKabupatenKota: selectedKabKota,
        selectedKecamatan: selectedKec,
        selectedDesaKelurahan: selectedDesa,
        provinsiList: provinsiList,
        kabupatenKotaList: kabKotaList,
        kecamatanList: kecList,
        desaKelurahanList: desaList,
        loadedLevels: loadedLevels,
        isLoading: false,
      );
    } catch (e) {
      if (!ref.mounted || token != _prefillToken) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  /// Resets all selections to empty while retaining top-level provinsi list.
  void reset() {
    ++_kabKotaToken;
    ++_kecamatanToken;
    ++_desaToken;
    ++_prefillToken;
    state = WilayahCascadeState(
      provinsiList: state.provinsiList,
      loadedLevels: state.loadedLevels.contains(WilayahLevel.provinsi)
          ? const {WilayahLevel.provinsi}
          : const {},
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
