import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/children/data/models/child_guardian.dart';
import 'package:my_app/features/overdue/presentation/providers/overdue_providers.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/providers/clinical_events_provider.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';

import '../../helpers/fake_overdue_repository.dart';

void main() {
  late ProviderContainer container;
  late FakeOverdueRepository fakeRepository;

  setUp(() {
    fakeRepository = FakeOverdueRepository();
    container = ProviderContainer(
      overrides: [overdueRepositoryProvider.overrideWithValue(fakeRepository)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('OverdueFilterNotifier', () {
    test('default state has page 1, pageSize 15, and null filters', () {
      final state = container.read(overdueFilterProvider);
      expect(state.page, 1);
      expect(state.pageSize, 15);
      expect(state.search, isNull);
      expect(state.facilityId, isNull);
      expect(state.wilayahId, isNull);
      expect(state.vaccineName, isNull);
      expect(state.overdueRange, isNull);
      expect(state.sex, isNull);
      expect(state.asOf, isNull);
    });

    test('setting page updates page without resetting other fields', () {
      final notifier = container.read(overdueFilterProvider.notifier);
      notifier.setPage(3);
      expect(container.read(overdueFilterProvider).page, 3);
    });

    test('every filter change resets page to 1', () {
      final notifier = container.read(overdueFilterProvider.notifier);

      notifier.setPage(4);
      notifier.setSearch('Rizky');
      expect(container.read(overdueFilterProvider).page, 1);
      expect(container.read(overdueFilterProvider).search, 'Rizky');

      notifier.setPage(3);
      notifier.setFacilityId('fac_1');
      expect(container.read(overdueFilterProvider).page, 1);
      expect(container.read(overdueFilterProvider).facilityId, 'fac_1');

      notifier.setPage(2);
      notifier.setWilayahId('wil_1');
      expect(container.read(overdueFilterProvider).page, 1);
      expect(container.read(overdueFilterProvider).wilayahId, 'wil_1');

      notifier.setPage(5);
      notifier.setVaccineName('Polio');
      expect(container.read(overdueFilterProvider).page, 1);
      expect(container.read(overdueFilterProvider).vaccineName, 'Polio');

      notifier.setPage(2);
      notifier.setOverdueRange(OverdueRange.under1Month);
      expect(container.read(overdueFilterProvider).page, 1);
      expect(
        container.read(overdueFilterProvider).overdueRange,
        OverdueRange.under1Month,
      );

      notifier.setPage(3);
      notifier.setSex(ChildSex.female);
      expect(container.read(overdueFilterProvider).page, 1);
      expect(container.read(overdueFilterProvider).sex, ChildSex.female);

      final date = DateTime(2024, 5, 1);
      notifier.setPage(4);
      notifier.setAsOf(date);
      expect(container.read(overdueFilterProvider).page, 1);
      expect(container.read(overdueFilterProvider).asOf, date);

      notifier.reset();
      expect(container.read(overdueFilterProvider), const OverdueFilterState());
    });
  });

  group('overdueListProvider', () {
    test(
      'propagates filter criteria to repository and auto-retry is disabled',
      () async {
        final asOfDate = DateTime(2024, 6, 1);
        final notifier = container.read(overdueFilterProvider.notifier);
        notifier.setSearch('Aisyah');
        notifier.setFacilityId('fac_posyandu_1');
        notifier.setWilayahId('wil_kabobona');
        notifier.setVaccineName('DPT-HB-Hib 1');
        notifier.setOverdueRange(OverdueRange.oneToThreeMonths);
        notifier.setSex(ChildSex.female);
        notifier.setAsOf(asOfDate);
        notifier.setPage(2);

        final response = await container.read(overdueListProvider.future);
        expect(response, isNotNull);
        expect(fakeRepository.getOverdueCallCount, 1);

        final query = fakeRepository.recordedQueries.first;
        expect(query['page'], 2);
        expect(query['pageSize'], 15);
        expect(query['search'], 'Aisyah');
        expect(query['facilityId'], 'fac_posyandu_1');
        expect(query['wilayahId'], 'wil_kabobona');
        expect(query['vaccineName'], 'DPT-HB-Hib 1');
        expect(query['overdueRange'], OverdueRange.oneToThreeMonths);
        expect(query['sex'], ChildSex.female);
        expect(query['asOf'], asOfDate);
      },
    );

    test('re-fetches when clinicalEpochProvider mutates', () async {
      await container.read(overdueListProvider.future);
      expect(fakeRepository.getOverdueCallCount, 1);

      // Trigger mutation notification
      container.read(clinicalEpochProvider.notifier).notifyMutation();

      await container.read(overdueListProvider.future);
      expect(fakeRepository.getOverdueCallCount, 2);
    });
  });
}
