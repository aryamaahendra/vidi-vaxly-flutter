import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:aldol/app/app.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/features/children/data/models/child_detail.dart';
import 'package:aldol/features/children/data/models/child_guardian.dart';
import 'package:aldol/features/children/data/models/child_list_item.dart';
import 'package:aldol/features/children/data/models/paginated_children.dart';
import 'package:aldol/shared/models/catalogs.dart';
import 'package:aldol/shared/models/facility.dart';
import 'package:aldol/shared/models/immunization_status.dart';
import 'package:aldol/shared/models/overdue.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/catalogs_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/facility_repository.dart';
import 'package:aldol/shared/repositories/immunization_status_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';
import 'package:aldol/shared/repositories/visits_repository.dart';
import 'package:aldol/shared/repositories/wilayah_repository.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_catalogs_repository.dart';
import '../helpers/fake_children_repository.dart';
import '../helpers/fake_facility_repository.dart';
import '../helpers/fake_immunization_status_repository.dart';
import '../helpers/fake_overdue_repository.dart';
import '../helpers/fake_token_storage.dart';
import '../helpers/fake_visits_repository.dart';
import '../helpers/fake_locale_storage.dart';
import '../helpers/fake_wilayah_repository.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  const staffUser = CurrentUser(
    id: 'usr_staff_melati',
    name: 'Kader Melati',
    email: 'kader.dolo@aldol.local',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac_kabobona',
        name: 'Posyandu Kabobona',
        type: FacilityType.posyandu,
        code: 'PSY-KB-01',
        wilayahId: 'wil_kabobona',
      ),
    ],
  );

  final testChildDetail = ChildDetail(
    id: 'ch_test_1',
    name: 'Muhammad Rizky',
    nik: '3201010101230001',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    bloodType: ChildBloodType.o,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    placeOfBirth: 'Bogor',
    wilayah: const ChildWilayahSummary(
      id: 'wil_kabobona',
      name: 'Kabobona',
      code: '72.01.01.2001',
      level: 'DESA_KELURAHAN',
    ),
    guardians: const [
      ChildGuardian(
        id: 'cg_test_1',
        name: 'Siti Rahma',
        relationshipType: ChildRelationshipType.mother,
        nik: '3201015505900001',
        phone: '+6281234567890',
        address: 'Desa Kabobona RT 01 / RW 02',
      ),
    ],
    createdAt: DateTime(2023, 6, 15),
    updatedAt: DateTime(2023, 6, 15),
  );

  final testCatalogs = const Catalogs(
    vaccines: [
      Vaccine(
        id: 'vac_polio',
        name: 'Polio (bOPV)',
        description: 'Oral Polio Vaccine',
        doses: [
          VaccineDoseSchedule(
            id: 'vd_polio_1',
            vaccineId: 'vac_polio',
            doseNumber: 1,
            recommendedAgeMonths: 1,
          ),
        ],
      ),
    ],
    reactionTypes: [
      ReactionType(id: 'rx_fever', name: 'Demam Ringan', active: true),
    ],
  );

  final testStatus = ImmunizationStatus(
    childId: 'ch_test_1',
    childOverallStatus: ChildOverallStatus.overdue,
    seriesCompletion: const SeriesCompletion(
      isComplete: false,
      totalSeries: 5,
      completedSeries: 1,
    ),
    overdueDoses: [
      DoseStatusResult(
        vaccineId: 'vac_polio',
        vaccineName: 'Polio (bOPV)',
        doseNumber: 2,
        status: DoseStatus.overdue,
        recommendedAgeMonths: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
    nextDueDoses: const [],
    vaccines: const [],
  );

  Widget createSweepApp({
    required FakeTokenStorage tokenStorage,
    required FakeAuthRepository authRepo,
    required FakeChildrenRepository childrenRepo,
    required FakeVisitsRepository visitsRepo,
    required FakeOverdueRepository overdueRepo,
    required FakeFacilityRepository facilityRepo,
    required FakeCatalogsRepository catalogsRepo,
    required FakeImmunizationStatusRepository immStatusRepo,
    required FakeWilayahRepository wilayahRepo,
    required double textScale,
  }) {
    return ProviderScope(
      overrides: [
        fakeLocaleStorageOverride,
        databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        authRepositoryProvider.overrideWithValue(authRepo),
        childrenRepositoryProvider.overrideWithValue(childrenRepo),
        visitsRepositoryProvider.overrideWithValue(visitsRepo),
        overdueRepositoryProvider.overrideWithValue(overdueRepo),
        facilityRepositoryProvider.overrideWithValue(facilityRepo),
        catalogsRepositoryProvider.overrideWithValue(catalogsRepo),
        immunizationStatusRepositoryProvider.overrideWithValue(immStatusRepo),
        wilayahRepositoryProvider.overrideWithValue(wilayahRepo),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) {
            return MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: const MyApp(),
            );
          },
        ),
      ),
    );
  }

  group('Viewport & Text-Scale Sweep Test (400, 700, 1000, 1400 px)', () {
    const widths = [400.0, 700.0, 1000.0, 1400.0];
    const textScales = [1.0, 1.5];

    for (final width in widths) {
      for (final textScale in textScales) {
        testWidgets(
          'Width ${width.toInt()}px @ ${textScale}x text scale produces 0 overflows across clinical navigation',
          (tester) async {
            tester.view.physicalSize = Size(width, 1000);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            });

            final tokenStorage = FakeTokenStorage(accessToken: 'mock_token');
            final authRepo = FakeAuthRepository(
              tokenStorage: tokenStorage,
              currentUser: staffUser,
            );
            final childrenRepo = FakeChildrenRepository(
              childDetail: testChildDetail,
              childrenList: PaginatedChildren(
                items: [
                  ChildListItem(
                    id: testChildDetail.id,
                    name: testChildDetail.name,
                    medicalRecordId: testChildDetail.medicalRecordId,
                    dateOfBirth: testChildDetail.dateOfBirth,
                    sex: testChildDetail.sex,
                    wilayah: testChildDetail.wilayah,
                  ),
                ],
                total: 1,
                page: 1,
                pageSize: 15,
                totalPages: 1,
              ),
            );
            final visitsRepo = FakeVisitsRepository();
            final overdueRepo = FakeOverdueRepository(
              overdueResponse: OverdueListResponse(
                items: [
                  OverdueChild(
                    id: testChildDetail.id,
                    name: testChildDetail.name,
                    medicalRecordId: testChildDetail.medicalRecordId,
                    facilityId: 'fac_kabobona',
                    facilityName: 'Posyandu Kabobona',
                    wilayahId: 'wil_kabobona',
                    wilayahName: 'Kabobona',
                    dateOfBirth: testChildDetail.dateOfBirth,
                    sex: testChildDetail.sex,
                    daysOverdue: 25,
                    overdueDoses: [
                      OverdueChildDose(
                        vaccineName: 'Polio (bOPV)',
                        doseNumber: 2,
                        dueDate: DateTime(2023, 8, 15),
                        recommendedAgeMonths: 2,
                        daysOverdue: 25,
                      ),
                    ],
                  ),
                ],
                total: 1,
                page: 1,
                pageSize: 15,
                totalPages: 1,
                hasNextPage: false,
                hasPreviousPage: false,
              ),
            );
            final facilityRepo = FakeFacilityRepository(
              myFacilities: [
                const Facility(
                  id: 'fac_kabobona',
                  name: 'Posyandu Kabobona',
                  type: FacilityType.posyandu,
                  code: 'PSY-KB-01',
                  wilayahId: 'wil_kabobona',
                  active: true,
                ),
              ],
            );
            final catalogsRepo = FakeCatalogsRepository(catalogs: testCatalogs);
            final immStatusRepo = FakeImmunizationStatusRepository(
              status: testStatus,
            );
            final wilayahRepo = FakeWilayahRepository();

            await tester.pumpWidget(
              createSweepApp(
                tokenStorage: tokenStorage,
                authRepo: authRepo,
                childrenRepo: childrenRepo,
                visitsRepo: visitsRepo,
                overdueRepo: overdueRepo,
                facilityRepo: facilityRepo,
                catalogsRepo: catalogsRepo,
                immStatusRepo: immStatusRepo,
                wilayahRepo: wilayahRepo,
                textScale: textScale,
              ),
            );
            await tester.pumpAndSettle();

            // 1. Dashboard /home
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on /home at ${width}px @ ${textScale}x',
            );

            // 2. Scanner /scan
            if (width < 600) {
              await tester.tap(
                find.descendant(
                  of: find.byKey(const Key('compact_floating_dock')),
                  matching: find.byIcon(RemixIcons.qr_code_line),
                ),
              );
            } else {
              await tester.tap(
                find.descendant(
                  of: find.byType(FSidebar),
                  matching: find.text('Scanner'),
                ),
                warnIfMissed: false,
              );
            }
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on /scan at ${width}px @ ${textScale}x',
            );

            // 3. Children roster /children
            if (width < 600) {
              await tester.tap(
                find.descendant(
                  of: find.byKey(const Key('compact_floating_dock')),
                  matching: find.bySemanticsLabel('Children'),
                ),
              );
            } else {
              await tester.tap(
                find.descendant(
                  of: find.byType(FSidebar),
                  matching: find.text('Children'),
                ),
                warnIfMissed: false,
              );
            }
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on /children at ${width}px @ ${textScale}x',
            );

            // 4. Overdue outreach /overdue
            if (width < 600) {
              await tester.tap(
                find.descendant(
                  of: find.byKey(const Key('compact_floating_dock')),
                  matching: find.bySemanticsLabel(RegExp(r'^Overdue')),
                ),
              );
            } else {
              await tester.tap(
                find.descendant(
                  of: find.byType(FSidebar),
                  matching: find.text('Overdue'),
                ),
                warnIfMissed: false,
              );
            }
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on /overdue at ${width}px @ ${textScale}x',
            );

            // 5. Profile /profile
            if (width < 600) {
              await tester.tap(
                find.descendant(
                  of: find.byKey(const Key('compact_floating_dock')),
                  matching: find.bySemanticsLabel('Profile'),
                ),
              );
            } else {
              await tester.tap(
                find.descendant(
                  of: find.byType(FSidebar),
                  matching: find.text('Profile'),
                ),
                warnIfMissed: false,
              );
            }
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on /profile at ${width}px @ ${textScale}x',
            );
          },
        );
      }
    }
  });
}
