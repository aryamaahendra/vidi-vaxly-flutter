import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/catalogs.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/facility_repository.dart';

/// Test fake for [FacilityRepository] providing controllable in-memory facility data.
class FakeFacilityRepository implements FacilityRepository {
  FakeFacilityRepository({
    this.myFacilities,
    this.facilitiesList,
    this.shouldFail = false,
    this.failureException,
    this.apiClient,
  });

  @override
  final ApiClient? apiClient;

  List<Facility>? myFacilities;
  PaginatedList<Facility>? facilitiesList;
  bool shouldFail;
  AppException? failureException;

  int getMyFacilitiesCallCount = 0;
  int getFacilitiesCallCount = 0;

  final List<
    ({
      int page,
      int pageSize,
      String? search,
      String? wilayahId,
      FacilityType? type,
    })
  >
  recordedCalls = [];
  static const defaultFacility = Facility(
    id: 'fac_posyandu_melati',
    name: 'Posyandu Melati',
    type: FacilityType.posyandu,
    address: 'Jl. Melati No. 10',
    code: 'POS-001',
    wilayahId: 'wil_kabobona',
    active: true,
  );

  @override
  Future<List<Facility>> getMyFacilities() async {
    getMyFacilitiesCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch my facilities',
            code: AppErrorCode.networkError,
          );
    }
    return myFacilities ?? [defaultFacility];
  }

  @override
  Future<PaginatedList<Facility>> getFacilities({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? wilayahId,
    FacilityType? type,
    String? sortBy,
    String? sortOrder,
  }) async {
    getFacilitiesCallCount++;
    recordedCalls.add((
      page: page,
      pageSize: pageSize,
      search: search,
      wilayahId: wilayahId,
      type: type,
    ));
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch facilities',
            code: AppErrorCode.networkError,
          );
    }
    return facilitiesList ??
        PaginatedList<Facility>(
          items: myFacilities ?? [defaultFacility],
          total: (myFacilities ?? [defaultFacility]).length,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
  }
}
