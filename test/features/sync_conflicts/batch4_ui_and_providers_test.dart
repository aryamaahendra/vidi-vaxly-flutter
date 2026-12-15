import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/connectivity/connectivity_provider.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/core/sync/sync_constants.dart';
import 'package:my_app/core/sync/sync_engine.dart';
import 'package:my_app/core/sync/sync_state.dart';
import 'package:my_app/features/children/presentation/providers/children_providers.dart';
import 'package:my_app/features/children/presentation/widgets/immunization_status_card.dart';
import 'package:my_app/features/children/presentation/widgets/visit_timeline_card.dart';
import 'package:my_app/features/scan/presentation/widgets/triage_summary_card.dart';
import 'package:my_app/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';
import 'package:my_app/features/sync_conflicts/presentation/widgets/duplicate_child_nik_dialog.dart';
import 'package:my_app/features/sync_conflicts/presentation/widgets/duplicate_dose_dialog.dart';
import 'package:my_app/features/sync_conflicts/presentation/widgets/duplicate_guardian_nik_dialog.dart';
import 'package:my_app/features/sync_conflicts/presentation/widgets/version_conflict_dialog.dart';
import 'package:my_app/features/visits/presentation/providers/visits_providers.dart';
import 'package:my_app/features/visits/presentation/views/edit_visit_draft_screen.dart';
import 'package:my_app/shared/models/child_detail.dart';
import 'package:my_app/shared/models/child_guardian.dart';
import 'package:my_app/shared/models/child_guardian_input.dart';
import 'package:my_app/shared/models/child_list_item.dart';
import 'package:my_app/shared/models/clinical_triage.dart';
import 'package:my_app/shared/models/create_child_request.dart';
import 'package:my_app/shared/models/update_child_request.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/providers/clinical_events_provider.dart';
import 'package:my_app/shared/providers/immunization_status_providers.dart';
import 'package:my_app/shared/repositories/catalogs_repository.dart';
import 'package:my_app/shared/repositories/children_local_store.dart';
import 'package:my_app/shared/repositories/immunization_status_repository.dart';
import 'package:my_app/shared/widgets/ambiguous_write_timeout_dialog.dart';

import '../../helpers/fake_catalogs_repository.dart';
import '../../helpers/fake_children_repository.dart';
import '../../helpers/fake_immunization_status_repository.dart';
import '../../helpers/fake_token_storage.dart';
import '../../helpers/fake_visits_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

class _OfflineConnectivityNotifier extends ConnectivityNotifier {
  @override
  ConnectivityState build() =>
      const ConnectivityState(isDeviceOnline: false, isManualOffline: false);
}

class _OnlineConnectivityNotifier extends ConnectivityNotifier {
  @override
  ConnectivityState build() =>
      const ConnectivityState(isDeviceOnline: true, isManualOffline: false);
}

class _AuthSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
    CurrentUser(
      id: 'user-1',
      email: 'staff@example.com',
      name: 'Staff',
      role: UserRole.staff,
      status: UserStatus.active,
      facilities: [],
    ),
  );
}

class _ThrowingSyncEngine extends SyncEngine {
  @override
  SyncEngineState build() => const SyncEngineState();

  @override
  Future<void> resolveVersionConflictKeepMerged({
    required String operationId,
    required Map<String, dynamic> updatedPayload,
    required int serverVersion,
  }) async {
    throw const AppException('Resolution failed on server');
  }

  @override
  Future<void> resolveDuplicateChildNikLinkExisting({
    required String operationId,
  }) async {
    throw const AppException('Child link failed');
  }

  @override
  Future<void> resolveDuplicateGuardianNikLinkExisting({
    required String operationId,
  }) async {
    throw const AppException('Guardian link failed');
  }

  @override
  Future<void> resolveDuplicateDoseRemove({
    required String operationId,
    required List<int> indicesToRemove,
  }) async {
    throw const AppException('Dose removal failed');
  }
}

class _HangingCommitVisitsRepository extends FakeVisitsRepository {
  _HangingCommitVisitsRepository({required super.initialVisits});

  final Completer<Visit> commitCompleter = Completer<Visit>();
  int commitCalls = 0;

  @override
  Future<Visit> commitVisit(String id) {
    commitCalls++;
    capturedCommitIds.add(id);
    return commitCompleter.future;
  }
}

void main() {
  group('Batch 4: Offline clinical honesty', () {
    test('ChildrenLocalStore.lookupTriage sets childOverallStatus to null when uncached', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'ch-local-1',
              serverId: const Value('ch-server-1'),
              medicalRecordId: const Value('MR-1001'),
              fullName: 'Siti Aminah',
              rawJson: jsonEncode({
                'id': 'ch-server-1',
                'name': 'Siti Aminah',
                'dateOfBirth': '2025-01-01T00:00:00.000Z',
                'sex': 'female',
                'medicalRecordId': 'MR-1001',
                'active': true,
                'wilayah': {'id': 'wil-1', 'name': 'Desa Sukamaju'},
                'version': 1,
                'guardians': const [],
              }),
            ),
          );

      final store = ChildrenLocalStore(db);
      final triage = await store.lookupTriage('MR-1001');

      expect(triage, isNotNull);
      expect(triage!.immunizationStatus.childOverallStatus, isNull);
    });

    testWidgets(
      'TriageSummaryCard shows neutral "Status available when online" badge when status is null',
      (tester) async {
        final triage = ClinicalTriage(
          id: 'ch-1',
          name: 'Siti Aminah',
          sex: ChildSex.female,
          dateOfBirth: DateTime(2025, 1, 1),
          medicalRecordId: 'MR-1001',
          active: true,
          wilayah: const ChildWilayahSummary(
            id: 'wil-1',
            name: 'Desa Sukamaju',
          ),
          immunizationStatus: const TriageImmunizationStatus(
            childId: 'ch-1',
            childOverallStatus: null,
            dosesCompleted: 0,
          ),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              sessionProvider.overrideWith(() => _AuthSessionNotifier()),
            ],
            child: SingleChildScrollView(
              child: TriageSummaryCard(triage: triage),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Status available when online'), findsOneWidget);
        expect(find.text('Up to Date'), findsNothing);
      },
    );

    testWidgets(
      'ImmunizationStatusCard shows neutral offline notice instead of red error',
      (tester) async {
        final fakeImmRepo = FakeImmunizationStatusRepository(
          shouldFail: true,
          failureException: const AppException(
            'Available when online',
            code: AppErrorCode.networkError,
          ),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              connectivityProvider.overrideWith(
                () => _OfflineConnectivityNotifier(),
              ),
              immunizationStatusRepositoryProvider.overrideWithValue(
                fakeImmRepo,
              ),
            ],
            child: const ImmunizationStatusCard(childId: 'ch-1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Immunization eligibility is available when online'),
          findsOneWidget,
        );
        expect(find.text('Failed to load immunization status'), findsNothing);
      },
    );
  });

  group('Batch 4: Conflict dialogs & stuck-conflict discard', () {
    testWidgets(
      'DuplicateChildNikDialog and DuplicateGuardianNikDialog validate 16-digit NIK',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final childItem = SyncOutboxData(
          seq: 1,
          operationId: 'op-child-1',
          userId: 'user-1',
          type: OutboxOpType.createChild,
          payloadJson: jsonEncode({'name': 'Ayu', 'nik': '123'}),
          status: OutboxStatus.conflict,
          errorCode: SyncErrorCode.duplicateChildNik,
          serverRecordJson: jsonEncode({'name': 'Ayu Server', 'nik': '123'}),
          retryCount: 0,
          createdAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              syncEngineProvider.overrideWith(() => _ThrowingSyncEngine()),
            ],
            child: Builder(
              builder: (context) => FButton(
                onPress: () =>
                    showDuplicateChildNikDialog(context, item: childItem),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('duplicate_child_edit_nik_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('NIK must be exactly 16 digits.'), findsOneWidget);

        // Also test error banner on failed resolution
        await tester.tap(
          find.byKey(const Key('duplicate_child_confirm_checkbox')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('duplicate_child_link_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );

        // Close dialog & test guardian dialog
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        final guardianItem = SyncOutboxData(
          seq: 2,
          operationId: 'op-guard-1',
          userId: 'user-1',
          type: OutboxOpType.createChild,
          payloadJson: jsonEncode({
            'name': 'Ayu',
            'guardian': {'nik': '999'},
          }),
          status: OutboxStatus.conflict,
          errorCode: SyncErrorCode.duplicateGuardianNik,
          serverRecordJson: jsonEncode({'name': 'Ibu Ayu', 'nik': '999'}),
          retryCount: 0,
          createdAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              syncEngineProvider.overrideWith(() => _ThrowingSyncEngine()),
            ],
            child: Builder(
              builder: (context) => FButton(
                onPress: () =>
                    showDuplicateGuardianNikDialog(context, item: guardianItem),
                child: const Text('Open Guardian'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Guardian'));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('duplicate_guardian_edit_nik_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('NIK must be exactly 16 digits.'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('duplicate_guardian_link_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'VersionConflictDialog and DuplicateDoseDialog display inline error banners on failure',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1100);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final versionItem = SyncOutboxData(
          seq: 1,
          operationId: 'op-ver-1',
          userId: 'user-1',
          type: OutboxOpType.updateChild,
          payloadJson: jsonEncode({'name': 'Ayu'}),
          status: OutboxStatus.conflict,
          errorCode: SyncErrorCode.versionConflict,
          baseVersion: 1,
          serverRecordJson: jsonEncode({'name': 'Ayu Server', 'version': 2}),
          retryCount: 0,
          createdAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              syncEngineProvider.overrideWith(() => _ThrowingSyncEngine()),
            ],
            child: Builder(
              builder: (context) => FButton(
                onPress: () =>
                    showVersionConflictDialog(context, item: versionItem),
                child: const Text('Open Version'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Version'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('version_conflict_resubmit')));
        await tester.pumpAndSettle();
        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        final doseItem = SyncOutboxData(
          seq: 2,
          operationId: 'op-dose-1',
          userId: 'user-1',
          type: OutboxOpType.createVisit,
          payloadJson: jsonEncode({
            'immunizations': [
              {'vaccineId': 'vac-1', 'doseNumber': 1},
            ],
          }),
          status: OutboxStatus.conflict,
          errorCode: SyncErrorCode.duplicateImmunizationDose,
          existingImmunizationsJson: jsonEncode([
            {'vaccineId': 'vac-1', 'vaccineName': 'BCG', 'doseNumber': 1},
          ]),
          retryCount: 0,
          createdAt: DateTime(2026, 1, 1),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              syncEngineProvider.overrideWith(() => _ThrowingSyncEngine()),
            ],
            child: Builder(
              builder: (context) => FButton(
                onPress: () => showDuplicateDoseDialog(context, item: doseItem),
                child: const Text('Open Dose'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Dose'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('duplicate_dose_remove_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'SyncConflictsScreen renders Discard Local Change for rejected/unknown rows and discards after confirmation',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-rejected-1',
                type: OutboxOpType.updateChild,
                status: const Value(OutboxStatus.rejected),
                errorCode: const Value('VALIDATION_FAILED'),
                errorMessage: const Value('Invalid payload'),
                payloadJson: jsonEncode({'name': 'Budi'}),
              ),
            );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('discard_outbox_op-rejected-1')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('discard_outbox_op-rejected-1')));
        await tester.pumpAndSettle();

        expect(find.text('Discard this local change?'), findsOneWidget);
        await tester.tap(
          find.byKey(const Key('confirm_discard_outbox_op-rejected-1')),
        );
        await tester.pumpAndSettle();

        final remaining = await db.select(db.syncOutbox).get();
        expect(remaining, isEmpty);
      },
    );
  });

  group('Batch 4: Timeout dialog, VisitTimelineCard & EditVisitDraftScreen', () {
    testWidgets('AmbiguousWriteTimeoutDialog includes Cancel button', (
      tester,
    ) async {
      var outboxCalled = false;
      var retryCalled = false;

      await tester.pumpWidget(
        ForuiTestWrapper(
          child: Builder(
            builder: (context) => FButton(
              onPress: () => showAmbiguousWriteTimeoutDialog(
                context,
                onSaveToOutbox: () => outboxCalled = true,
                onRetry: () => retryCalled = true,
              ),
              child: const Text('Show Timeout'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show Timeout'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('ambiguous_timeout_cancel_button')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const Key('ambiguous_timeout_cancel_button')),
      );
      await tester.pumpAndSettle();

      expect(outboxCalled, isFalse);
      expect(retryCalled, isFalse);
      expect(find.text('Connection Timed Out'), findsNothing);
    });

    testWidgets(
      'VisitTimelineCard disables re-entrant commit while commit is in flight',
      (tester) async {
        final draftVisit = Visit(
          id: 'vis-1',
          childId: 'ch-1',
          facilityId: 'fac-1',
          recordedById: 'user-1',
          status: VisitStatus.uncommitted,
          active: true,
          visitDate: DateTime(2026, 2, 1),
          recordedAt: DateTime(2026, 2, 1),
          isDateEstimated: false,
          createdAt: DateTime(2026, 2, 1),
          updatedAt: DateTime(2026, 2, 1),
          facility: const VisitFacility(id: 'fac-1', name: 'Posyandu Melati'),
          recordedBy: const VisitUser(id: 'user-1', name: 'Bidan'),
        );
        final repo = _HangingCommitVisitsRepository(
          initialVisits: [draftVisit],
        );
        final child = ChildDetail(
          id: 'ch-1',
          name: 'Ayu',
          dateOfBirth: DateTime(2025, 1, 1),
          sex: ChildSex.female,
          medicalRecordId: 'MR-1',
          active: true,
          wilayah: const ChildWilayahSummary(id: 'wil-1', name: 'Desa'),
        );

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              visitsRepositoryProvider.overrideWithValue(repo),
              connectivityProvider.overrideWith(
                () => _OnlineConnectivityNotifier(),
              ),
            ],
            child: SingleChildScrollView(
              child: VisitTimelineCard(child: child),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('commit_draft_button_vis-1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_commit_draft_button')));
        await tester.pump();

        expect(repo.commitCalls, 1);
        expect(find.text('Committing…'), findsOneWidget);

        // Complete commit so no pending timers/futures remain
        repo.commitCompleter.complete(
          Visit(
            id: 'vis-1',
            childId: 'ch-1',
            facilityId: 'fac-1',
            recordedById: 'user-1',
            status: VisitStatus.committed,
            active: true,
            visitDate: DateTime(2026, 2, 1),
            recordedAt: DateTime(2026, 2, 1),
            isDateEstimated: false,
            createdAt: DateTime(2026, 2, 1),
            updatedAt: DateTime(2026, 2, 1),
            facility: const VisitFacility(id: 'fac-1', name: 'Posyandu Melati'),
            recordedBy: const VisitUser(id: 'user-1', name: 'Bidan'),
          ),
        );
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'EditVisitDraftScreen commit timeout retry only retries commitDraft without re-running updateDraft',
      (tester) async {
        final draftVisit = Visit(
          id: 'vis-edit-1',
          childId: 'ch-1',
          facilityId: 'fac-1',
          recordedById: 'user-1',
          status: VisitStatus.uncommitted,
          active: true,
          visitDate: DateTime(2026, 2, 1),
          recordedAt: DateTime(2026, 2, 1),
          isDateEstimated: false,
          createdAt: DateTime(2026, 2, 1),
          updatedAt: DateTime(2026, 2, 1),
          facility: const VisitFacility(id: 'fac-1', name: 'Posyandu Melati'),
          recordedBy: const VisitUser(id: 'user-1', name: 'Bidan'),
        );
        final visitsRepo = FakeVisitsRepository(initialVisits: [draftVisit]);
        visitsRepo.nextCommitError = const AmbiguousWriteTimeoutException();

        await tester.pumpWidget(
          ForuiTestWrapper(
            overrides: [
              visitsRepositoryProvider.overrideWithValue(visitsRepo),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              catalogsRepositoryProvider.overrideWithValue(
                FakeCatalogsRepository(),
              ),
              immunizationStatusRepositoryProvider.overrideWithValue(
                FakeImmunizationStatusRepository(),
              ),
              connectivityProvider.overrideWith(
                () => _OnlineConnectivityNotifier(),
              ),
              sessionProvider.overrideWith(() => _AuthSessionNotifier()),
            ],
            child: const EditVisitDraftScreen(
              childId: 'ch-1',
              visitId: 'vis-edit-1',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final commitBtn = find.byKey(const Key('save_and_commit_draft_button'));
        await tester.ensureVisible(commitBtn);
        await tester.tap(commitBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('confirm_commit_draft_dialog_button')),
        );
        await tester.pumpAndSettle();

        expect(visitsRepo.capturedUpdateCalls.length, 1);
        expect(visitsRepo.capturedCommitIds.length, 1);
        expect(find.text('Connection Timed Out'), findsOneWidget);

        await tester.tap(
          find.byKey(const Key('ambiguous_timeout_retry_button')),
        );
        await tester.pumpAndSettle();

        // Update was NOT re-run; only commit was retried
        expect(visitsRepo.capturedUpdateCalls.length, 1);
        expect(visitsRepo.capturedCommitIds.length, 2);
      },
    );
  });

  group('Batch 4: Provider invalidation via clinicalEpochProvider', () {
    test(
      'providers re-evaluate when clinicalEpochProvider increments',
      () async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final fakeChildrenRepo = FakeChildrenRepository();
        final fakeImmRepo = FakeImmunizationStatusRepository();
        final fakeTokenStorage = FakeTokenStorage();
        await fakeTokenStorage.saveToken('token');

        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            tokenStorageProvider.overrideWithValue(fakeTokenStorage),
            childrenRepositoryProvider.overrideWithValue(fakeChildrenRepo),
            immunizationStatusRepositoryProvider.overrideWithValue(fakeImmRepo),
          ],
        );
        addTearDown(container.dispose);

        await container.read(sessionProvider.notifier).initFuture;
        container
            .read(sessionProvider.notifier)
            .setAuthenticated(
              const CurrentUser(
                id: 'user-1',
                email: 'staff@example.com',
                name: 'Staff',
                role: UserRole.staff,
                status: UserStatus.active,
              ),
            );

        final immQuery = const ImmunizationStatusQuery(childId: 'ch_test_1');
        final recQuery = const RecommendedDosesQuery(
          childId: 'ch_test_1',
          asOfDate: '2026-02-01',
        );

        await container.read(immunizationStatusProvider(immQuery).future);
        await container.read(visitRecommendedDosesProvider(recQuery).future);
        await container.read(recentChildrenProvider.future);
        await container.read(childBarcodeSvgProvider('ch_test_1').future);
        await container.read(childQrCodeSvgProvider('ch_test_1').future);

        expect(fakeImmRepo.getStatusCallCount, 2);
        expect(fakeChildrenRepo.getChildrenCallCount, 1);
        expect(fakeChildrenRepo.getBarcodeCallCount, 1);
        expect(fakeChildrenRepo.getQrCodeCallCount, 1);

        // Mutate via ChildActionsController -> notifies clinicalEpochProvider
        await container
            .read(childActionsControllerProvider)
            .registerChild(
              CreateChildRequest(
                name: 'Bayi',
                dateOfBirth: DateTime(2026, 1, 1),
                sex: ChildSex.male,
                wilayahId: 'wil_1',
                guardian: const ChildGuardianInput(
                  relationshipType: ChildRelationshipType.mother,
                ),
              ),
            );

        await container.read(immunizationStatusProvider(immQuery).future);
        await container.read(visitRecommendedDosesProvider(recQuery).future);
        await container.read(recentChildrenProvider.future);
        await container.read(childBarcodeSvgProvider('ch_test_1').future);
        await container.read(childQrCodeSvgProvider('ch_test_1').future);

        expect(fakeImmRepo.getStatusCallCount, 4);
        expect(fakeChildrenRepo.getChildrenCallCount, 2);
        expect(fakeChildrenRepo.getBarcodeCallCount, 2);
        expect(fakeChildrenRepo.getQrCodeCallCount, 2);

        // Also verify updateChild increments clinicalEpochProvider
        final epochBefore = container.read(clinicalEpochProvider);
        await container
            .read(childActionsControllerProvider)
            .updateChild(
              'ch_test_1',
              const UpdateChildRequest(name: 'Updated'),
            );
        expect(container.read(clinicalEpochProvider), epochBefore + 1);
      },
    );
  });
}
