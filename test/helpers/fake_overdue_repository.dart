import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';

/// Test fake for [OverdueRepository] providing controllable in-memory data,
/// recorded query parameters, and error simulation.
class FakeOverdueRepository implements OverdueRepository {
  FakeOverdueRepository({
    this.apiClient,
    this.overdueResponse,
    this.shouldFail = false,
    this.failureException,
  });

  @override
  final ApiClient? apiClient;

  OverdueListResponse? overdueResponse;
  bool shouldFail;
  Exception? failureException;

  int getOverdueCallCount = 0;
  final List<Map<String, dynamic>> recordedQueries = [];

  static final defaultOverdueChild = OverdueChild(
    id: 'ov_fake_1',
    name: 'Muhammad Rizky',
    medicalRecordId: 'IMN-2024-00042',
    facilityId: 'fac_posyandu_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_kabobona',
    wilayahName: 'Desa Kabobona',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    daysOverdue: 25,
    guardians: const [
      OverdueGuardian(
        id: 'cg_fake_1',
        name: 'Siti Rahma',
        phone: '+6281234567890',
        relationship: 'MOTHER',
      ),
    ],
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Polio 2',
        doseNumber: 2,
        dueDate: DateTime(2023, 8, 15),
        recommendedAgeMonths: 2,
        daysOverdue: 25,
      ),
    ],
  );

  @override
  Future<OverdueListResponse> getOverdue({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? facilityId,
    String? wilayahId,
    String? vaccineName,
    OverdueRange? overdueRange,
    ChildSex? sex,
    DateTime? asOf,
  }) async {
    getOverdueCallCount++;
    recordedQueries.add({
      'page': page,
      'pageSize': pageSize,
      'search': search,
      'facilityId': facilityId,
      'wilayahId': wilayahId,
      'vaccineName': vaccineName,
      'overdueRange': overdueRange,
      'sex': sex,
      'asOf': asOf,
    });

    if (shouldFail) {
      throw failureException ??
          Exception('FakeOverdueRepository simulated failure');
    }

    if (overdueResponse != null) {
      return overdueResponse!;
    }

    return OverdueListResponse(
      items: [defaultOverdueChild],
      total: 1,
      page: page,
      pageSize: pageSize,
      totalPages: 1,
      hasNextPage: false,
      hasPreviousPage: false,
    );
  }
}
