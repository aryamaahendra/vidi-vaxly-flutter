import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/features/home/presentation/providers/dashboard_providers.dart';
import 'package:my_app/shared/models/child_list_item.dart';
import 'package:my_app/shared/models/overdue.dart';
import 'package:my_app/shared/models/paginated_children.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/clinical_events_provider.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';
import 'package:my_app/core/storage/token_storage.dart';

import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_overdue_repository.dart';
import '../../helpers/fake_token_storage.dart';

void main() {
  late ProviderContainer container;
  late AppDatabase db;
  late FakeChildrenRepository fakeChildrenRepo;
  late FakeOverdueRepository fakeOverdueRepo;
  late FakeTokenStorage fakeTokenStorage;

  const mockUser = CurrentUser(
    id: 'user_1',
    name: 'Dr. Siti',
    email: 'siti@example.com',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_1',
        name: 'Posyandu Mawar',
        type: FacilityType.posyandu,
      ),
      AssignedFacility(
        id: 'fac_2',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
      ),
    ],
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    fakeChildrenRepo = FakeChildrenRepository();
    fakeOverdueRepo = FakeOverdueRepository();
    fakeTokenStorage = FakeTokenStorage();
    await fakeTokenStorage.saveToken('test_token');

    fakeChildrenRepo.childrenList = PaginatedChildren(
      items: [
        ChildListItem(
          id: 'ch_1',
          name: 'Muhammad Rizky',
          medicalRecordId: 'IMN-2024-00042',
          dateOfBirth: DateTime(2023, 6, 15),
          sex: ChildSex.male,
          wilayah: const ChildWilayahSummary(
            id: 'wil_1',
            name: 'Desa Kabobona',
          ),
        ),
      ],
      total: 42,
      page: 1,
      pageSize: 5,
      totalPages: 9,
    );

    fakeOverdueRepo.overdueResponse = OverdueListResponse(
      items: [
        OverdueChild(
          id: 'ov_1',
          name: 'Aisyah Putri',
          medicalRecordId: 'IMN-2024-00043',
          facilityId: 'fac_1',
          facilityName: 'Posyandu Mawar',
          wilayahId: 'wil_1',
          wilayahName: 'Desa Kabobona',
          dateOfBirth: DateTime(2023, 9, 20),
          sex: ChildSex.female,
          daysOverdue: 14,
        ),
      ],
      total: 7,
      page: 1,
      pageSize: 5,
      totalPages: 2,
      hasNextPage: true,
      hasPreviousPage: false,
    );

    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        tokenStorageProvider.overrideWithValue(fakeTokenStorage),
        childrenRepositoryProvider.overrideWithValue(fakeChildrenRepo),
        overdueRepositoryProvider.overrideWithValue(fakeOverdueRepo),
      ],
    );

    await container.read(sessionProvider.notifier).initFuture;
    container.read(sessionProvider.notifier).setAuthenticated(mockUser);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });
  group('DashboardNotifier & dashboardProvider', () {
    test('concurrently fetches children (pageSize=5) and overdue (pageSize=5) and aggregates with facilities', () async {
      final summary = await container.read(dashboardProvider.future);

      expect(summary.totalChildren, 42);
      expect(summary.recentChildren.length, 1);
      expect(summary.recentChildren.first.name, 'Muhammad Rizky');

      expect(summary.overdueCount, 7);
      expect(summary.topOverdueChildren.length, 1);
      expect(summary.topOverdueChildren.first.name, 'Aisyah Putri');

      expect(summary.assignedFacilityCount, 2);
      expect(summary.assignedFacilities.length, 2);
      expect(summary.assignedFacilities.first.name, 'Posyandu Mawar');

      expect(fakeChildrenRepo.getChildrenCallCount, 1);
      expect(fakeOverdueRepo.getOverdueCallCount, 1);
    });

    test('throws AppException 401 when session is not authenticated', () async {
      final unauthStorage = FakeTokenStorage(); // no token
      final unauthContainer = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          tokenStorageProvider.overrideWithValue(unauthStorage),
          childrenRepositoryProvider.overrideWithValue(fakeChildrenRepo),
          overdueRepositoryProvider.overrideWithValue(fakeOverdueRepo),
        ],
      );
      addTearDown(unauthContainer.dispose);
      await unauthContainer.read(sessionProvider.notifier).initFuture;

      expect(
        () => unauthContainer.read(dashboardProvider.future),
        throwsA(
          isA<AppException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', AppErrorCode.unauthorized),
        ),
      );
    });

    test('refresh() invalidates and refetches data', () async {
      await container.read(dashboardProvider.future);
      expect(fakeChildrenRepo.getChildrenCallCount, 1);
      expect(fakeOverdueRepo.getOverdueCallCount, 1);

      await container.read(dashboardProvider.notifier).refresh();
      expect(fakeChildrenRepo.getChildrenCallCount, 2);
      expect(fakeOverdueRepo.getOverdueCallCount, 2);
    });

    test(
      'automatically re-aggregates on clinicalEpochProvider mutation',
      () async {
        await container.read(dashboardProvider.future);
        expect(fakeChildrenRepo.getChildrenCallCount, 1);
        expect(fakeOverdueRepo.getOverdueCallCount, 1);

        container.read(clinicalEpochProvider.notifier).notifyMutation();

        await container.read(dashboardProvider.future);
        expect(fakeChildrenRepo.getChildrenCallCount, 2);
        expect(fakeOverdueRepo.getOverdueCallCount, 2);
      },
    );
  });
}
