import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/database/app_database.dart';

import 'conflict_flow_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  testWidgets(
    'VERSION_CONFLICT flow rotates baseVersion & operationId, unblocks dependent ops, and pushes',
    (tester) async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'srv-child-1',
              serverId: const Value('srv-child-1'),
              fullName: 'Budi Local',
              version: const Value(1),
              rawJson: jsonEncode({'id': 'srv-child-1', 'name': 'Budi Local'}),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-ver-1',
              type: 'update_child',
              targetServerId: const Value('srv-child-1'),
              baseVersion: const Value(1),
              status: const Value('conflict'),
              errorCode: const Value('VERSION_CONFLICT'),
              errorMessage: const Value('Version mismatch'),
              serverRecordJson: Value(
                jsonEncode({
                  'id': 'srv-child-1',
                  'name': 'Budi Server',
                  'nik': '3201010101010002',
                  'version': 3,
                }),
              ),
              payloadJson: jsonEncode({
                'name': 'Budi Local',
                'nik': '3201010101010001',
              }),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dep-visit',
              type: 'commit_visit',
              targetServerId: const Value('srv-visit-1'),
              baseVersion: const Value(1),
              status: const Value('dependency_failed'),
              errorCode: const Value('UPSTREAM_FAILED'),
              payloadJson: jsonEncode({}),
            ),
          );

      final pushedOps = <Map<String, dynamic>>[];
      final adapter = FakeConflictHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return conflictJsonResponse({
            'results': [
              for (final op in ops)
                {
                  'operationId': op['operationId'],
                  'status': 'applied',
                  'serverId': op['targetId'],
                  'version': 4,
                },
            ],
          });
        }
        return emptyConflictPullResponse();
      });

      await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('resolve_conflict_op-ver-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('version_conflict_dialog')), findsOneWidget);
      expect(find.text('Budi Server'), findsOneWidget);
      expect(find.text('Budi Local'), findsAtLeastNWidgets(1));

      // Use "Keep Server" shortcut then customize the name field.
      await tester.ensureVisible(
        find.byKey(const Key('version_conflict_keep_server')),
      );
      await tester.tap(find.byKey(const Key('version_conflict_keep_server')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('version_conflict_field_name')),
      );
      await tester.enterText(
        find.byKey(const Key('version_conflict_field_name')),
        'Budi Merged',
      );
      await tester.ensureVisible(
        find.byKey(const Key('version_conflict_resubmit')),
      );
      await tester.tap(find.byKey(const Key('version_conflict_resubmit')));
      await tester.pumpAndSettle();

      expect(pushedOps.length, 2);
      final resolvedOp = pushedOps.firstWhere(
        (o) => o['type'] == 'update_child',
      );
      expect(resolvedOp['operationId'], isNot('op-ver-1'));
      expect(resolvedOp['baseVersion'], 3);
      expect(resolvedOp['payload']['name'], 'Budi Merged');
      expect(resolvedOp['payload']['nik'], '3201010101010002');
      expect(pushedOps.any((o) => o['operationId'] == 'op-dep-visit'), isTrue);

      final remainingOutbox = await db.select(db.syncOutbox).get();
      expect(remainingOutbox, isEmpty);
    },
  );

  testWidgets(
    'DUPLICATE_CHILD_NIK Link to Existing Child atomically removes provisional child, rewires downstream ops, and pushes',
    (tester) async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'child-c1',
              clientId: const Value('child-c1'),
              fullName: 'Ayu Provisional',
              nik: const Value('3201010101010099'),
              isProvisional: const Value(true),
              rawJson: jsonEncode({
                'id': 'child-c1',
                'name': 'Ayu Provisional',
              }),
            ),
          );

      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'visit-c1',
              clientId: const Value('visit-c1'),
              childClientId: const Value('child-c1'),
              visitDate: const Value('2026-12-13'),
              status: const Value('UNCOMMITTED'),
              rawJson: jsonEncode({
                'id': 'visit-c1',
                'childId': 'child-c1',
                'status': 'UNCOMMITTED',
              }),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dup-child',
              type: 'create_child',
              targetClientId: const Value('child-c1'),
              status: const Value('conflict'),
              errorCode: const Value('DUPLICATE_CHILD_NIK'),
              errorMessage: const Value('Child NIK already exists'),
              serverRecordJson: Value(
                jsonEncode({
                  'id': 'srv-child-existing',
                  'fullName': 'Ayu Server',
                  'dateOfBirth': '2025-05-01',
                  'nik': '3201010101010099',
                  'medicalRecordId': 'IMN-2025-0042',
                  'wilayah': {'id': 'w-1', 'name': 'Desa Sukamaju'},
                  'version': 2,
                }),
              ),
              payloadJson: jsonEncode({
                'name': 'Ayu Provisional',
                'nik': '3201010101010099',
              }),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dep-update-child',
              type: 'update_child',
              targetClientId: const Value('child-c1'),
              baseVersion: const Value(1),
              status: const Value('dependency_failed'),
              errorCode: const Value('UPSTREAM_FAILED'),
              payloadJson: jsonEncode({'placeOfBirth': 'Bandung'}),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dep-create-visit',
              type: 'create_visit',
              targetClientId: const Value('visit-c1'),
              status: const Value('dependency_failed'),
              errorCode: const Value('UPSTREAM_FAILED'),
              payloadJson: jsonEncode({
                'childClientId': 'child-c1',
                'facilityId': 'fac-1',
                'visitDate': '2026-12-13T00:00:00Z',
              }),
            ),
          );

      final pushedOps = <Map<String, dynamic>>[];
      final adapter = FakeConflictHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return conflictJsonResponse({
            'results': [
              for (final op in ops)
                {
                  'operationId': op['operationId'],
                  'status': 'applied',
                  'serverId': op['type'] == 'create_visit'
                      ? 'srv-visit-99'
                      : 'srv-child-existing',
                  'version': 3,
                },
            ],
          });
        }
        return emptyConflictPullResponse();
      });

      await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('resolve_conflict_op-dup-child')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('duplicate_child_nik_conflict_dialog')),
        findsOneWidget,
      );
      expect(find.text('Ayu Server'), findsOneWidget);
      expect(find.text('2025-05-01'), findsOneWidget);
      expect(find.text('Desa Sukamaju'), findsOneWidget);

      // Confirm identity and link to existing child.
      await tester.ensureVisible(
        find.byKey(const Key('duplicate_child_confirm_checkbox')),
      );
      await tester.tap(
        find.byKey(const Key('duplicate_child_confirm_checkbox')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('duplicate_child_link_button')),
      );
      await tester.tap(find.byKey(const Key('duplicate_child_link_button')));
      await tester.pumpAndSettle();

      // Duplicate create_child was discarded; both downstream ops were rewired and pushed.
      expect(pushedOps.any((o) => o['type'] == 'create_child'), isFalse);
      final rewiredUpdate = pushedOps.firstWhere(
        (o) => o['operationId'] == 'op-dep-update-child',
      );
      expect(rewiredUpdate['targetId'], 'srv-child-existing');
      expect(rewiredUpdate['clientId'], isNull);

      final rewiredVisit = pushedOps.firstWhere(
        (o) => o['operationId'] == 'op-dep-create-visit',
      );
      expect(rewiredVisit['payload']['childId'], 'srv-child-existing');
      expect(rewiredVisit['payload'].containsKey('childClientId'), isFalse);

      // Provisional child removed, existing server child cached.
      final children = await db.select(db.cachedChildren).get();
      expect(children.length, 1);
      expect(children.first.serverId, 'srv-child-existing');
      expect(children.first.isProvisional, isFalse);

      // Cached visit rewired to srv-child-existing.
      final visits = await db.select(db.cachedVisits).get();
      expect(visits.first.childServerId, 'srv-child-existing');
      expect(visits.first.childClientId, isNull);

      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );

  testWidgets(
    'DUPLICATE_CHILD_NIK Edit NIK updates child NIK, rotates operationId, and pushes',
    (tester) async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'child-c-edit',
              clientId: const Value('child-c-edit'),
              fullName: 'Rina',
              nik: const Value('3201010101010099'),
              isProvisional: const Value(true),
              rawJson: jsonEncode({'id': 'child-c-edit', 'name': 'Rina'}),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dup-child-edit',
              type: 'create_child',
              targetClientId: const Value('child-c-edit'),
              status: const Value('conflict'),
              errorCode: const Value('DUPLICATE_CHILD_NIK'),
              serverRecordJson: Value(
                jsonEncode({
                  'id': 'srv-other',
                  'fullName': 'Other Child',
                  'dateOfBirth': '2025-01-01',
                }),
              ),
              payloadJson: jsonEncode({
                'name': 'Rina',
                'nik': '3201010101010099',
              }),
            ),
          );

      final pushedOps = <Map<String, dynamic>>[];
      final adapter = FakeConflictHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return conflictJsonResponse({
            'results': [
              for (final op in ops)
                {
                  'operationId': op['operationId'],
                  'status': 'applied',
                  'serverId': 'srv-child-rina',
                  'version': 1,
                },
            ],
          });
        }
        return emptyConflictPullResponse();
      });

      await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('resolve_conflict_op-dup-child-edit')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('duplicate_child_nik_input')),
      );
      await tester.enterText(
        find.byKey(const Key('duplicate_child_nik_input')),
        '3201010101017777',
      );
      await tester.ensureVisible(
        find.byKey(const Key('duplicate_child_edit_nik_button')),
      );
      await tester.tap(
        find.byKey(const Key('duplicate_child_edit_nik_button')),
      );
      await tester.pumpAndSettle();

      expect(pushedOps.length, 1);
      expect(pushedOps.first['operationId'], isNot('op-dup-child-edit'));
      expect(pushedOps.first['payload']['nik'], '3201010101017777');
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );

  testWidgets(
    'VERSION_CONFLICT Discard Local Edit adopts serverRecord and removes outbox row',
    (tester) async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'srv-child-d',
              serverId: const Value('srv-child-d'),
              fullName: 'Local Name',
              version: const Value(1),
              rawJson: jsonEncode({'id': 'srv-child-d', 'name': 'Local Name'}),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-ver-discard',
              type: 'update_child',
              targetServerId: const Value('srv-child-d'),
              baseVersion: const Value(1),
              status: const Value('conflict'),
              errorCode: const Value('VERSION_CONFLICT'),
              serverRecordJson: Value(
                jsonEncode({
                  'id': 'srv-child-d',
                  'name': 'Server Name',
                  'version': 5,
                }),
              ),
              payloadJson: jsonEncode({'name': 'Local Name'}),
            ),
          );

      final adapter = FakeConflictHttpClientAdapter((options) async {
        return emptyConflictPullResponse();
      });

      await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('resolve_conflict_op-ver-discard')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('version_conflict_discard_local')),
      );
      await tester.tap(find.byKey(const Key('version_conflict_discard_local')));
      await tester.pumpAndSettle();

      expect(await db.select(db.syncOutbox).get(), isEmpty);
      final children = await db.select(db.cachedChildren).get();
      expect(children.single.fullName, 'Server Name');
      expect(children.single.version, 5);
    },
  );
}
