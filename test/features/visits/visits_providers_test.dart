import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/features/visits/presentation/providers/visits_providers.dart';
import 'package:my_app/shared/models/facility.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';
import 'package:my_app/shared/providers/clinical_events_provider.dart';

import '../../helpers/fake_immunization_status_repository.dart';
import '../../helpers/fake_visits_repository.dart';

Visit buildTestVisit({
  required String id,
  required String childId,
  required DateTime visitDate,
  VisitStatus status = VisitStatus.committed,
  List<ImmunizationRecord> immunizations = const [],
  GrowthMeasurement? growthMeasurement,
}) {
  return Visit(
    id: id,
    childId: childId,
    facilityId: 'fac_1',
    recordedById: 'usr_1',
    status: status,
    committedAt: status == VisitStatus.committed ? visitDate : null,
    committedById: status == VisitStatus.committed ? 'usr_1' : null,
    active: true,
    visitDate: visitDate,
    recordedAt: visitDate,
    createdAt: visitDate,
    updatedAt: visitDate,
    facility: const VisitFacility(id: 'fac_1', name: 'Posyandu Mawar'),
    recordedBy: const VisitUser(id: 'usr_1', name: 'Bidan Nurlina'),
    immunizations: immunizations,
    growthMeasurement: growthMeasurement,
  );
}

void main() {
  group('Smart Facility Selector Helper (ADR 0012)', () {
    const facilityDesa1 = Facility(
      id: 'fac_desa_1',
      name: 'Posyandu Mawar 1',
      type: FacilityType.posyandu,
      wilayahId: 'wil_desa_10',
    );

    const facilityDesa2 = Facility(
      id: 'fac_desa_2',
      name: 'Posyandu Melati 2',
      type: FacilityType.posyandu,
      wilayahId: 'wil_desa_20',
    );

    const facilityKecamatanPuskesmas = Facility(
      id: 'fac_puskesmas_kec',
      name: 'Puskesmas Kecamatan Sejahtera',
      type: FacilityType.puskesmas,
      wilayahId: 'wil_kec_1',
    );

    test('returns NoAssignedFacilities when worker assigned facilities list is empty', () {
      final result = resolveSmartDefaultFacility(
        assignedFacilities: [],
        childWilayahId: 'wil_desa_10',
      );

      expect(result, isA<NoAssignedFacilities>());
    });

    test(
      'prioritizes assigned facility matching child Wilayah (Desa/Kelurahan)',
      () {
        final result = resolveSmartDefaultFacility(
          assignedFacilities: [facilityDesa2, facilityDesa1],
          childWilayahId: 'wil_desa_10',
        );

        expect(result, isA<FacilitySelected>());
        expect((result as FacilitySelected).facility.id, equals('fac_desa_1'));
      },
    );

    test('matches parent Kecamatan facility if no direct Desa match', () {
      final result = resolveSmartDefaultFacility(
        assignedFacilities: [facilityDesa2, facilityKecamatanPuskesmas],
        childWilayahId: 'wil_desa_other',
        parentKecamatanWilayahId: 'wil_kec_1',
      );

      expect(result, isA<FacilitySelected>());
      expect(
        (result as FacilitySelected).facility.id,
        equals('fac_puskesmas_kec'),
      );
    });

    test(
      'falls back to worker sole assigned facility when no Wilayah matches',
      () {
        final result = resolveSmartDefaultFacility(
          assignedFacilities: [facilityDesa2],
          childWilayahId: 'wil_desa_unrelated',
        );

        expect(result, isA<FacilitySelected>());
        expect((result as FacilitySelected).facility.id, equals('fac_desa_2'));
      },
    );

    test('returns AmbiguousFacilitySelection when multiple facilities exist with no Wilayah match', () {
      final result = resolveSmartDefaultFacility(
        assignedFacilities: [facilityDesa1, facilityDesa2],
        childWilayahId: 'wil_desa_99',
      );

      expect(result, isA<AmbiguousFacilitySelection>());
      expect(
        (result as AmbiguousFacilitySelection).availableFacilities.length,
        equals(2),
      );
    });
  });

  group('Derived Visit Selectors', () {
    late ProviderContainer container;
    late FakeVisitsRepository fakeVisitsRepo;

    final visit1 = buildTestVisit(
      id: 'vis_1',
      childId: 'ch_growth_1',
      visitDate: DateTime.parse('2026-01-01T08:00:00.000Z'),
      immunizations: [
        ImmunizationRecord(
          id: 'ir_1',
          visitId: 'vis_1',
          vaccineId: 'vac_hb0',
          doseNumber: 1,
          vaccineNameSnapshot: 'Hepatitis B 0',
          createdAt: DateTime.parse('2026-01-01T08:00:00.000Z'),
          updatedAt: DateTime.parse('2026-01-01T08:00:00.000Z'),
          vaccine: const ImmunizationVaccine(id: 'vac_hb0', name: 'HB 0'),
        ),
      ],
      growthMeasurement: GrowthMeasurement(
        id: 'gm_1',
        visitId: 'vis_1',
        weightKg: 3.2,
        heightCm: 49.0,
        headCircumferenceCm: 34.0,
        createdAt: DateTime.parse('2026-01-01T08:00:00.000Z'),
        updatedAt: DateTime.parse('2026-01-01T08:00:00.000Z'),
      ),
    );

    final visit2 = buildTestVisit(
      id: 'vis_2',
      childId: 'ch_growth_1',
      visitDate: DateTime.parse('2026-02-01T08:00:00.000Z'),
      immunizations: [
        ImmunizationRecord(
          id: 'ir_2',
          visitId: 'vis_2',
          vaccineId: 'vac_bcg',
          doseNumber: 1,
          vaccineNameSnapshot: 'BCG',
          createdAt: DateTime.parse('2026-02-01T08:00:00.000Z'),
          updatedAt: DateTime.parse('2026-02-01T08:00:00.000Z'),
          vaccine: const ImmunizationVaccine(id: 'vac_bcg', name: 'BCG'),
        ),
      ],
      growthMeasurement: GrowthMeasurement(
        id: 'gm_2',
        visitId: 'vis_2',
        weightKg: 4.4, // +1.2 kg
        heightCm: 54.5, // +5.5 cm
        headCircumferenceCm: 36.5, // +2.5 cm
        createdAt: DateTime.parse('2026-02-01T08:00:00.000Z'),
        updatedAt: DateTime.parse('2026-02-01T08:00:00.000Z'),
      ),
    );

    final visit3 = buildTestVisit(
      id: 'vis_3',
      childId: 'ch_growth_1',
      visitDate: DateTime.parse('2026-03-01T08:00:00.000Z'),
      growthMeasurement: GrowthMeasurement(
        id: 'gm_3',
        visitId: 'vis_3',
        weightKg: 5.3, // +0.9 kg
        heightCm: 58.0, // +3.5 cm
        headCircumferenceCm: 38.0, // +1.5 cm
        createdAt: DateTime.parse('2026-03-01T08:00:00.000Z'),
        updatedAt: DateTime.parse('2026-03-01T08:00:00.000Z'),
      ),
    );

    final draftVisit = buildTestVisit(
      id: 'vis_draft',
      childId: 'ch_growth_1',
      visitDate: DateTime.parse('2026-04-01T08:00:00.000Z'),
      status: VisitStatus.uncommitted,
      immunizations: [
        ImmunizationRecord(
          id: 'ir_draft',
          visitId: 'vis_draft',
          vaccineId: 'vac_polio1',
          doseNumber: 1,
          vaccineNameSnapshot: 'Polio 1',
          createdAt: DateTime.parse('2026-04-01T08:00:00.000Z'),
          updatedAt: DateTime.parse('2026-04-01T08:00:00.000Z'),
          vaccine: const ImmunizationVaccine(id: 'vac_polio1', name: 'Polio 1'),
        ),
      ],
    );

    setUp(() {
      fakeVisitsRepo = FakeVisitsRepository(
        // Delivered in mixed/reverse order to verify sorting logic and draft exclusion
        initialVisits: [draftVisit, visit3, visit1, visit2],
      );

      container = ProviderContainer(
        overrides: [visitsRepositoryProvider.overrideWithValue(fakeVisitsRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('childPriorImmunizationsProvider extracts only doses from COMMITTED visits and excludes UNCOMMITTED draft visits', () async {
      await container.read(childVisitsProvider('ch_growth_1').future);

      final recordsAsync = container.read(
        childPriorImmunizationsProvider('ch_growth_1'),
      );
      expect(recordsAsync.hasValue, isTrue);

      final records = recordsAsync.value!;
      // Only doses from committed visits (visit1 and visit2) must be returned; draftVisit dose must be excluded
      expect(records.length, equals(2));
      expect(
        records.map((r) => r.vaccineNameSnapshot).toList(),
        containsAll(['BCG', 'Hepatitis B 0']),
      );
      expect(records.map((r) => r.id).toList(), isNot(contains('ir_draft')));
    });

    test('childGrowthHistoryProvider calculates chronological weight and height deltas', () async {
      await container.read(childVisitsProvider('ch_growth_1').future);

      final growthAsync = container.read(
        childGrowthHistoryProvider('ch_growth_1'),
      );
      expect(growthAsync.hasValue, isTrue);

      final points = growthAsync.value!;
      expect(points.length, equals(3));

      // Point 1 (Oldest, baseline)
      expect(points[0].visitId, equals('vis_1'));
      expect(points[0].measurement.weightKg, equals(3.2));
      expect(points[0].weightDeltaKg, isNull);
      expect(points[0].heightDeltaCm, isNull);
      expect(points[0].daysSincePrevious, isNull);

      // Point 2 (Visit 2 - Visit 1)
      expect(points[1].visitId, equals('vis_2'));
      expect(points[1].measurement.weightKg, equals(4.4));
      expect(points[1].weightDeltaKg, equals(1.2));
      expect(points[1].heightDeltaCm, equals(5.5));
      expect(points[1].headCircumferenceDeltaCm, equals(2.5));
      expect(points[1].daysSincePrevious, equals(31));

      // Point 3 (Visit 3 - Visit 2)
      expect(points[2].visitId, equals('vis_3'));
      expect(points[2].measurement.weightKg, equals(5.3));
      expect(points[2].weightDeltaKg, equals(0.9));
      expect(points[2].heightDeltaCm, equals(3.5));
      expect(points[2].headCircumferenceDeltaCm, equals(1.5));
      expect(points[2].daysSincePrevious, equals(28));
    });
  });

  group('Recommended Dose Provider', () {
    test('queries immunization status with asOf date', () async {
      final fakeImmRepo = FakeImmunizationStatusRepository();
      final container = ProviderContainer(
        overrides: [
          immunizationStatusRepositoryProvider.overrideWithValue(fakeImmRepo),
        ],
      );

      final status = await container.read(
        visitRecommendedDosesProvider(
          const RecommendedDosesQuery(
            childId: 'ch_rec_1',
            asOfDate: '2026-04-15',
          ),
        ).future,
      );

      expect(fakeImmRepo.lastChildId, equals('ch_rec_1'));
      expect(fakeImmRepo.lastAsOf, equals(DateTime.parse('2026-04-15')));
      expect(status, isNotNull);
      container.dispose();
    });
  });

  group('VisitSubmissionNotifier & Idempotency Key Stability', () {
    late ProviderContainer container;
    late FakeVisitsRepository fakeVisitsRepo;

    setUp(() {
      fakeVisitsRepo = FakeVisitsRepository();
      container = ProviderContainer(
        overrides: [visitsRepositoryProvider.overrideWithValue(fakeVisitsRepo)],
      );
    });

    tearDown(() {
      container.dispose();
    });

    test('generates UUIDv4 on start and reuses exact same key across retries on error', () async {
      final notifier = container.read(visitSubmissionProvider.notifier);
      final initialKey = container.read(visitSubmissionProvider).idempotencyKey;

      expect(initialKey, isNotEmpty);
      // Valid UUIDv4 format check
      expect(
        RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        ).hasMatch(initialKey),
        isTrue,
      );

      // Simulate a network failure on the first try
      fakeVisitsRepo.nextCreateError = const AppException(
        'Network error',
        code: AppErrorCode.networkError,
      );

      final request = CreateVisitRequest(
        childId: 'ch_idemp_1',
        facilityId: 'fac_1',
        visitDate: DateTime.parse('2026-05-01T08:00:00.000Z'),
        commit: true,
      );

      final result1 = await notifier.submitVisit(request);
      expect(result1, isNull);
      expect(container.read(visitSubmissionProvider).hasError, isTrue);

      // Crucial: key remains identical after failure
      expect(
        container.read(visitSubmissionProvider).idempotencyKey,
        equals(initialKey),
      );

      // Retry submission (simulate user tapping retry)
      final result2 = await notifier.submitVisit(request);
      expect(result2, isNotNull);
      expect(result2!.id, startsWith('vis_fake_'));
      expect(container.read(visitSubmissionProvider).isSuccess, isTrue);

      // Verify captured repository calls used the EXACT same idempotency key for both attempts
      expect(fakeVisitsRepo.capturedIdempotencyKeys.length, equals(2));
      expect(fakeVisitsRepo.capturedIdempotencyKeys[0], equals(initialKey));
      expect(fakeVisitsRepo.capturedIdempotencyKeys[1], equals(initialKey));

      // Fresh key only generated when explicitly reset for a new visit
      notifier.resetKey();
      final freshKey = container.read(visitSubmissionProvider).idempotencyKey;
      expect(freshKey, isNot(equals(initialKey)));
    });

    test('updates draft visit and commits draft visit', () async {
      final notifier = container.read(visitSubmissionProvider.notifier);

      final createReq = CreateVisitRequest(
        childId: 'ch_draft_1',
        facilityId: 'fac_1',
        visitDate: DateTime.parse('2026-05-10T08:00:00.000Z'),
        commit: false, // create as draft
      );

      final createdDraft = await notifier.submitVisit(createReq);
      expect(createdDraft, isNotNull);
      expect(createdDraft!.isDraft, isTrue);

      // Update draft
      final updated = await notifier.updateDraft(
        createdDraft.id,
        const UpdateVisitRequest(temperature: 36.9),
        childId: 'ch_draft_1',
      );
      expect(updated, isNotNull);
      expect(updated!.temperature, equals(36.9));

      // Commit draft
      final committed = await notifier.commitDraft(
        createdDraft.id,
        childId: 'ch_draft_1',
      );
      expect(committed, isNotNull);
      expect(committed!.isCommitted, isTrue);
      expect(committed.status, equals(VisitStatus.committed));
    });

    test('submission actions increment clinicalEpochProvider', () async {
      final notifier = container.read(visitSubmissionProvider.notifier);
      expect(container.read(clinicalEpochProvider), equals(0));

      final createReq = CreateVisitRequest(
        childId: 'ch_epoch_1',
        facilityId: 'fac_1',
        visitDate: DateTime.parse('2026-05-10T08:00:00.000Z'),
        commit: false,
      );

      final created = await notifier.submitVisit(createReq);
      expect(created, isNotNull);
      expect(container.read(clinicalEpochProvider), equals(1));

      await notifier.updateDraft(
        created!.id,
        const UpdateVisitRequest(temperature: 37.0),
        childId: 'ch_epoch_1',
      );
      expect(container.read(clinicalEpochProvider), equals(2));

      await notifier.commitDraft(created.id, childId: 'ch_epoch_1');
      expect(container.read(clinicalEpochProvider), equals(3));
    });
  });
}
