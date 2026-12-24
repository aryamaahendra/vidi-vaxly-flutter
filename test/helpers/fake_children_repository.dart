import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/features/children/data/models/child_detail.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_list_item.dart';
import 'package:aldol/features/children/data/models/child_registration_result.dart';
import 'package:aldol/shared/models/child_update_result.dart';
import 'package:aldol/features/children/data/models/clinical_triage.dart';
import 'package:aldol/features/children/data/models/create_child_request.dart';
import 'package:aldol/features/children/data/models/paginated_children.dart';
import 'package:aldol/features/children/data/models/update_child_request.dart';
import 'package:aldol/features/children/data/repositories/children_repository.dart';
import 'package:aldol/shared/models/immunization_status.dart';

/// Test fake for [ChildrenRepository] providing controllable in-memory data.
class FakeChildrenRepository implements ChildrenRepository {
  FakeChildrenRepository({
    this.apiClient,
    this.childrenList,
    this.childDetail,
    this.barcodeSvg = '<svg>barcode</svg>',
    this.qrCodeSvg = '<svg>qrcode</svg>',
    this.triageResult,
    this.shouldFail = false,
    this.failureException,
    this.createResult,
  });

  @override
  final ApiClient? apiClient;

  PaginatedChildren? childrenList;
  ChildDetail? childDetail;
  String barcodeSvg;
  String qrCodeSvg;
  ClinicalTriage? triageResult;
  bool shouldFail;
  AppException? failureException;
  ChildRegistrationResult? createResult;

  int getChildrenCallCount = 0;
  int createChildCallCount = 0;
  int getChildCallCount = 0;
  int updateChildCallCount = 0;
  int getBarcodeCallCount = 0;
  int getQrCodeCallCount = 0;
  int lookupTriageCallCount = 0;

  static final defaultChildDetail = ChildDetail(
    id: 'ch_test_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    placeOfBirth: 'Bogor',
    guardians: const [
      ChildGuardian(
        id: 'cg_test_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
        address: 'Jl. Melati No. 12',
      ),
    ],
    createdAt: DateTime(2024, 1, 1),
    updatedAt: DateTime(2024, 1, 1),
  );

  @override
  Future<PaginatedChildren> getChildren({
    int page = 1,
    int pageSize = 15,
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    String? guardianProfileId,
    ChildOverallStatus? immunizationStatus,
  }) async {
    getChildrenCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch children',
            code: AppErrorCode.networkError,
          );
    }

    return childrenList ??
        PaginatedChildren(
          items: [
            ChildListItem(
              id: defaultChildDetail.id,
              name: defaultChildDetail.name,
              medicalRecordId: defaultChildDetail.medicalRecordId,
              dateOfBirth: defaultChildDetail.dateOfBirth,
              sex: defaultChildDetail.sex,
              wilayah: defaultChildDetail.wilayah,
              guardians: defaultChildDetail.guardians,
            ),
          ],
          total: 1,
          page: page,
          pageSize: pageSize,
          totalPages: 1,
        );
  }

  @override
  Future<ChildRegistrationResult> createChild(
    CreateChildRequest request, {
    bool forceOutbox = false,
    String? idempotencyKey,
  }) async {
    createChildCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to create child',
            code: AppErrorCode.networkError,
          );
    }

    return createResult ?? ChildRegistrationSuccess(defaultChildDetail);
  }

  @override
  Future<ChildDetail> getChild(String id) async {
    getChildCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch child detail',
            code: AppErrorCode.networkError,
          );
    }

    return childDetail ?? defaultChildDetail;
  }

  bool lastUpdateQueuedOffline = false;
  bool nextLookupIsOfflineMiss = false;

  @override
  Future<ChildUpdateResult> updateChild(
    String id,
    UpdateChildRequest request, {
    bool forceOutbox = false,
  }) async {
    updateChildCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to update child',
            code: AppErrorCode.networkError,
          );
    }

    final current = childDetail ?? defaultChildDetail;
    final cleared = request.clearedFields;
    final updated = ChildDetail(
      id: current.id,
      name: request.name ?? current.name,
      nik: cleared.contains('nik') ? null : (request.nik ?? current.nik),
      placeOfBirth: cleared.contains('placeOfBirth')
          ? null
          : (request.placeOfBirth ?? current.placeOfBirth),
      dateOfBirth: request.dateOfBirth ?? current.dateOfBirth,
      sex: request.sex ?? current.sex,
      bloodType: cleared.contains('bloodType')
          ? null
          : (request.bloodType ?? current.bloodType),
      medicalRecordId: current.medicalRecordId,
      disability: cleared.contains('disability')
          ? null
          : (request.disability ?? current.disability),
      contraindicationNotes: cleared.contains('contraindicationNotes')
          ? null
          : (request.contraindicationNotes ?? current.contraindicationNotes),
      active: current.active,
      wilayah: request.wilayahId != null
          ? ChildWilayahSummary(
              id: request.wilayahId!,
              name: 'Updated Wilayah',
              level: 'DESA_KELURAHAN',
            )
          : current.wilayah,
      guardians: current.guardians,
      createdAt: current.createdAt,
      updatedAt: DateTime.now(),
    );
    return ChildUpdateResult(
      child: updated,
      queuedOffline: forceOutbox || lastUpdateQueuedOffline,
    );
  }

  @override
  Future<String> getCardBarcodeSvg(String id) async {
    getBarcodeCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch barcode SVG',
            code: AppErrorCode.networkError,
          );
    }

    return barcodeSvg;
  }

  @override
  Future<String> getCardQrCodeSvg(String id) async {
    getQrCodeCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to fetch QR code SVG',
            code: AppErrorCode.networkError,
          );
    }

    return qrCodeSvg;
  }

  @override
  Future<TriageLookupOutcome> lookupTriageOutcome(
    String medicalRecordId,
  ) async {
    final triage = await lookupTriage(medicalRecordId);
    return triage != null
        ? TriageOutcomeFound(triage)
        : TriageOutcomeNotFound(isOfflineMiss: nextLookupIsOfflineMiss);
  }

  @override
  Future<ClinicalTriage?> lookupTriage(String medicalRecordId) async {
    lookupTriageCallCount++;
    if (shouldFail) {
      throw failureException ??
          const AppException(
            'Failed to lookup triage',
            code: AppErrorCode.networkError,
          );
    }

    return triageResult;
  }
}
