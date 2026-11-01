import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/shared/models/immunization_status.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';

/// Test fake for [ImmunizationStatusRepository] providing controllable in-memory status responses.
class FakeImmunizationStatusRepository implements ImmunizationStatusRepository {
  FakeImmunizationStatusRepository({
    this.status,
    this.shouldFail = false,
    this.failureException,
    this.apiClient,
  });

  @override
  final ApiClient? apiClient;

  ImmunizationStatus? status;
  bool shouldFail;
  AppException? failureException;

  int getStatusCallCount = 0;
  String? lastChildId;
  DateTime? lastAsOf;

  static final defaultStatus = ImmunizationStatus(
    childId: 'ch_test_001',
    childOverallStatus: ChildOverallStatus.upToDate,
    seriesCompletion: const SeriesCompletion(
      isComplete: false,
      totalSeries: 5,
      completedSeries: 2,
    ),
    vaccines: [
      VaccineStatusResult(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio (bOPV)',
        totalDoses: 4,
        administeredDoses: 1,
        isComplete: false,
        doses: [
          DoseStatusResult(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio (bOPV)',
            doseNumber: 1,
            status: DoseStatus.administered,
            recommendedAgeMonths: 1,
            dueDate: DateTime(2026, 1, 15),
            administeredDate: DateTime(2026, 1, 16),
          ),
          DoseStatusResult(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio (bOPV)',
            doseNumber: 2,
            status: DoseStatus.notYetDue,
            recommendedAgeMonths: 2,
            dueDate: DateTime(2026, 2, 15),
          ),
        ],
      ),
    ],
    nextDueDoses: [
      DoseStatusResult(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio (bOPV)',
        doseNumber: 2,
        status: DoseStatus.notYetDue,
        recommendedAgeMonths: 2,
        dueDate: DateTime(2026, 2, 15),
      ),
    ],
    overdueDoses: const [],
  );

  @override
  Future<ImmunizationStatus> getStatus(String childId, {DateTime? asOf}) async {
    getStatusCallCount++;
    lastChildId = childId;
    lastAsOf = asOf;

    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to compute immunization status',
            code: AppErrorCode.networkError,
          );
    }

    return status ?? defaultStatus;
  }
}
