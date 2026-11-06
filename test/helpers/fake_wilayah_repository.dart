import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/wilayah.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';

/// Test fake for [WilayahRepository] providing controllable in-memory regional data.
class FakeWilayahRepository implements WilayahRepository {
  FakeWilayahRepository({
    this.wilayahList,
    this.shouldFail = false,
    this.failureException,
    this.apiClient,
  });

  @override
  final ApiClient? apiClient;

  List<Wilayah>? wilayahList;
  bool shouldFail;
  AppException? failureException;

  int getWilayahCallCount = 0;
  final List<
    ({
      int page,
      int pageSize,
      WilayahLevel? level,
      String? parentId,
      String? search,
    })
  >
  recordedCalls = [];

  static const defaultProvinsi = Wilayah(
    id: 'wil_prov_sulteng',
    level: WilayahLevel.provinsi,
    code: '72',
    name: 'SULAWESI TENGAH',
  );

  static const defaultKabupaten = Wilayah(
    id: 'wil_kab_sigi',
    level: WilayahLevel.kabupatenKota,
    code: '72.10',
    name: 'KABUPATEN SIGI',
    parentId: 'wil_prov_sulteng',
    parent: WilayahParent(
      id: 'wil_prov_sulteng',
      name: 'SULAWESI TENGAH',
      level: WilayahLevel.provinsi,
    ),
  );

  static const defaultKecamatan = Wilayah(
    id: 'wil_kec_dolo',
    level: WilayahLevel.kecamatan,
    code: '72.10.12',
    name: 'KECAMATAN DOLO',
    parentId: 'wil_kab_sigi',
    parent: WilayahParent(
      id: 'wil_kab_sigi',
      name: 'KABUPATEN SIGI',
      level: WilayahLevel.kabupatenKota,
      parentId: 'wil_prov_sulteng',
      parent: WilayahParent(
        id: 'wil_prov_sulteng',
        name: 'SULAWESI TENGAH',
        level: WilayahLevel.provinsi,
      ),
    ),
  );

  static const defaultDesa = Wilayah(
    id: 'wil_desa_kabobona',
    level: WilayahLevel.desaKelurahan,
    code: '72.10.12.2011',
    name: 'KABOBONA',
    parentId: 'wil_kec_dolo',
    parent: WilayahParent(
      id: 'wil_kec_dolo',
      name: 'KECAMATAN DOLO',
      level: WilayahLevel.kecamatan,
      parentId: 'wil_kab_sigi',
      parent: WilayahParent(
        id: 'wil_kab_sigi',
        name: 'KABUPATEN SIGI',
        level: WilayahLevel.kabupatenKota,
        parentId: 'wil_prov_sulteng',
        parent: WilayahParent(
          id: 'wil_prov_sulteng',
          name: 'SULAWESI TENGAH',
          level: WilayahLevel.provinsi,
        ),
      ),
    ),
  );

  static const defaultItems = [
    defaultProvinsi,
    defaultKabupaten,
    defaultKecamatan,
    defaultDesa,
  ];

  @override
  Future<PaginatedList<Wilayah>> getWilayah({
    int page = 1,
    int pageSize = 15,
    WilayahLevel? level,
    String? parentId,
    String? search,
  }) async {
    getWilayahCallCount++;
    recordedCalls.add((
      page: page,
      pageSize: pageSize,
      level: level,
      parentId: parentId,
      search: search,
    ));
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch wilayah',
            code: AppErrorCode.networkError,
          );
    }

    var items = wilayahList ?? defaultItems;
    if (level != null) {
      items = items.where((w) => w.level == level).toList();
    }
    if (parentId != null && parentId.isNotEmpty) {
      items = items.where((w) => w.parentId == parentId).toList();
    }
    if (search != null && search.isNotEmpty) {
      final query = search.toLowerCase();
      items = items
          .where(
            (w) =>
                w.name.toLowerCase().contains(query) ||
                w.code.toLowerCase().contains(query) ||
                w.id.toLowerCase() == query,
          )
          .toList();
    }

    final start = (page - 1) * pageSize;
    final paged = start >= items.length
        ? <Wilayah>[]
        : items.skip(start).take(pageSize).toList();

    return PaginatedList<Wilayah>(
      items: paged,
      total: items.length,
      page: page,
      pageSize: pageSize,
      totalPages: (items.length / pageSize).ceil().clamp(1, 9999),
    );
  }
}
