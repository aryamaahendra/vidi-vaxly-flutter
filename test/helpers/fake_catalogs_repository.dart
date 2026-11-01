import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';

/// Test fake for [CatalogsRepository] providing controllable in-memory reference catalog data.
class FakeCatalogsRepository implements CatalogsRepository {
  FakeCatalogsRepository({
    this.catalogs,
    this.vaccinesList,
    this.reactionTypesList,
    this.shouldFail = false,
    this.failureException,
    this.apiClient,
  });

  @override
  final ApiClient? apiClient;

  Catalogs? catalogs;
  PaginatedList<Vaccine>? vaccinesList;
  PaginatedList<ReactionType>? reactionTypesList;
  bool shouldFail;
  AppException? failureException;

  int getCatalogsCallCount = 0;
  int getVaccinesCallCount = 0;
  int getReactionTypesCallCount = 0;

  static const defaultDose = VaccineDoseSchedule(
    id: 'vds_polio_1',
    vaccineId: 'vac_polio',
    doseNumber: 1,
    recommendedAgeMonths: 1,
    active: true,
  );

  static const defaultVaccine = Vaccine(
    id: 'vac_polio',
    name: 'Polio (bOPV)',
    description: 'Oral Poliovirus Vaccine',
    active: true,
    doses: [defaultDose],
  );

  static const defaultReactionType = ReactionType(
    id: 'rx_fever',
    name: 'Demam Ringan',
    description: 'Peningkatan suhu tubuh',
    active: true,
  );

  static const defaultCatalogs = Catalogs(
    vaccines: [defaultVaccine],
    reactionTypes: [defaultReactionType],
  );

  @override
  Future<Catalogs> getCatalogs() async {
    getCatalogsCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch catalogs',
            code: AppErrorCode.networkError,
          );
    }
    return catalogs ?? defaultCatalogs;
  }

  @override
  Future<PaginatedList<Vaccine>> getVaccines({
    int page = 1,
    int pageSize = 50,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    getVaccinesCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch vaccines',
            code: AppErrorCode.networkError,
          );
    }
    return vaccinesList ??
        PaginatedList<Vaccine>(
          items: (catalogs ?? defaultCatalogs).vaccines,
          total: (catalogs ?? defaultCatalogs).vaccines.length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
  }

  @override
  Future<PaginatedList<ReactionType>> getReactionTypes({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? sortBy,
    String? sortOrder,
  }) async {
    getReactionTypesCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch reaction types',
            code: AppErrorCode.networkError,
          );
    }
    return reactionTypesList ??
        PaginatedList<ReactionType>(
          items: (catalogs ?? defaultCatalogs).reactionTypes,
          total: (catalogs ?? defaultCatalogs).reactionTypes.length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
  }
}
