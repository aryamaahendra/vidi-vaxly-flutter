import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/database/app_database.dart';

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
    'DUPLICATE_GUARDIAN_NIK Link Existing Guardian sets guardianProfileId, rotates operationId, and pushes',
    (tester) async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dup-guardian',
              type: 'create_child',
              targetClientId: const Value('child-c2'),
              status: const Value('conflict'),
              errorCode: const Value('DUPLICATE_GUARDIAN_NIK'),
              errorMessage: const Value('Guardian NIK already exists'),
              serverRecordJson: Value(
                jsonEncode({
                  'id': 'guardian-srv-1',
                  'name': 'Ibu Sari',
                  'nik': '3201010101018888',
                  'phone': '08123456789',
                }),
              ),
              payloadJson: jsonEncode({
                'name': 'Dina',
                'guardianClientId': 'g-c1',
                'guardian': {
                  'relationshipType': 'MOTHER',
                  'name': 'Ibu Sari',
                  'nik': '3201010101018888',
                },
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
                  'serverId': 'srv-child-2',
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
        find.byKey(const Key('resolve_conflict_op-dup-guardian')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('duplicate_guardian_nik_dialog')),
        findsOneWidget,
      );
      expect(find.text('Ibu Sari'), findsOneWidget);
      expect(find.text('3201010101018888'), findsAtLeastNWidgets(1));

      await tester.ensureVisible(
        find.byKey(const Key('duplicate_guardian_link_button')),
      );
      await tester.tap(find.byKey(const Key('duplicate_guardian_link_button')));
      await tester.pumpAndSettle();

      expect(pushedOps.length, 1);
      final op = pushedOps.first;
      expect(op['operationId'], isNot('op-dup-guardian'));
      expect(op['payload']['guardian'], {
        'relationshipType': 'MOTHER',
        'guardianProfileId': 'guardian-srv-1',
      });
      expect(op['payload'].containsKey('guardianClientId'), isFalse);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );

  testWidgets(
    'DUPLICATE_IMMUNIZATION_DOSE Override & Resubmit sets overrideDuplicate: true and rotates operationId',
    (tester) async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dup-dose',
              type: 'create_visit',
              targetClientId: const Value('visit-c2'),
              status: const Value('conflict'),
              errorCode: const Value('DUPLICATE_IMMUNIZATION_DOSE'),
              errorMessage: const Value('Duplicate dose detected'),
              existingImmunizationsJson: Value(
                jsonEncode([
                  {
                    'vaccineId': 'vac-bcg',
                    'vaccineName': 'BCG',
                    'doseNumber': 1,
                    'administeredAt': '2026-11-01',
                    'facilityName': 'Posyandu Melati',
                    'visitStatus': 'COMMITTED',
                  },
                ]),
              ),
              payloadJson: jsonEncode({
                'childId': 'srv-child-1',
                'facilityId': 'fac-1',
                'visitDate': '2026-12-13T00:00:00Z',
                'immunizations': [
                  {'vaccineId': 'vac-bcg', 'doseNumber': 1},
                ],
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
                  'serverId': 'srv-visit-2',
                  'version': 1,
                },
            ],
          });
        }
        return emptyConflictPullResponse();
      });

      await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('resolve_conflict_op-dup-dose')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('duplicate_dose_dialog')), findsOneWidget);
      expect(find.text('BCG'), findsOneWidget);
      expect(find.text('Dose 1'), findsOneWidget);
      expect(find.text('Posyandu Melati'), findsOneWidget);
      expect(find.text('COMMITTED'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('duplicate_dose_override_button')),
      );
      await tester.tap(find.byKey(const Key('duplicate_dose_override_button')));
      await tester.pumpAndSettle();

      expect(pushedOps.length, 1);
      final op = pushedOps.first;
      expect(op['operationId'], isNot('op-dup-dose'));
      final imms = op['payload']['immunizations'] as List;
      expect(imms.first['overrideDuplicate'], isTrue);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );

  testWidgets(
    'DUPLICATE_IMMUNIZATION_DOSE Remove Duplicate Dose strips duplicate immunization and pushes',
    (tester) async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dup-dose-rm',
              type: 'create_visit',
              targetClientId: const Value('visit-c3'),
              status: const Value('conflict'),
              errorCode: const Value('DUPLICATE_IMMUNIZATION_DOSE'),
              errorMessage: const Value('Duplicate dose detected'),
              existingImmunizationsJson: Value(
                jsonEncode([
                  {
                    'vaccineId': 'vac-bcg',
                    'vaccineName': 'BCG',
                    'doseNumber': 1,
                    'administeredAt': '2026-11-01',
                    'facilityName': 'Posyandu Melati',
                    'visitStatus': 'COMMITTED',
                  },
                ]),
              ),
              payloadJson: jsonEncode({
                'childId': 'srv-child-1',
                'facilityId': 'fac-1',
                'visitDate': '2026-12-13T00:00:00Z',
                'immunizations': [
                  {
                    'vaccineId': 'vac-bcg',
                    'doseNumber': 1,
                    'clientId': 'imm-1',
                  },
                  {
                    'vaccineId': 'vac-polio',
                    'doseNumber': 1,
                    'clientId': 'imm-2',
                  },
                ],
                'kipiReports': [
                  {'reactionTypeId': 'rx-1', 'immunizationClientId': 'imm-1'},
                ],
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
                  'serverId': 'srv-visit-3',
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
        find.byKey(const Key('resolve_conflict_op-dup-dose-rm')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('duplicate_dose_remove_button')),
      );
      await tester.tap(find.byKey(const Key('duplicate_dose_remove_button')));
      await tester.pumpAndSettle();

      // Linked KIPI report requires explicit confirmation before removal.
      expect(
        find.byKey(const Key('duplicate_dose_confirm_remove_button')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const Key('duplicate_dose_confirm_remove_button')),
      );
      await tester.pumpAndSettle();

      expect(pushedOps.length, 1);
      final op = pushedOps.first;
      expect(op['operationId'], isNot('op-dup-dose-rm'));
      final imms = op['payload']['immunizations'] as List;
      expect(imms.length, 1);
      expect(imms.first['vaccineId'], 'vac-polio');
      expect(op['payload']['kipiReports'], isEmpty);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );

  testWidgets(
    'DUPLICATE_GUARDIAN_NIK Update NIK updates guardian NIK, rotates operationId, and pushes',
    (tester) async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-dup-g-edit',
              type: 'create_child',
              targetClientId: const Value('child-c-g'),
              status: const Value('conflict'),
              errorCode: const Value('DUPLICATE_GUARDIAN_NIK'),
              serverRecordJson: Value(
                jsonEncode({'id': 'g-srv', 'name': 'Other', 'nik': '1111'}),
              ),
              payloadJson: jsonEncode({
                'name': 'Tono',
                'guardian': {
                  'relationshipType': 'MOTHER',
                  'name': 'Ibu',
                  'nik': '1111',
                },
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
                  'serverId': 'srv-child-tono',
                  'version': 1,
                },
            ],
          });
        }
        return emptyConflictPullResponse();
      });

      await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('resolve_conflict_op-dup-g-edit')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('duplicate_guardian_nik_input')),
      );
      await tester.enterText(
        find.byKey(const Key('duplicate_guardian_nik_input')),
        '3201010101019999',
      );
      await tester.ensureVisible(
        find.byKey(const Key('duplicate_guardian_edit_nik_button')),
      );
      await tester.tap(
        find.byKey(const Key('duplicate_guardian_edit_nik_button')),
      );
      await tester.pumpAndSettle();

      expect(pushedOps.length, 1);
      expect(pushedOps.first['operationId'], isNot('op-dup-g-edit'));
      expect(pushedOps.first['payload']['guardian']['nik'], '3201010101019999');
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    },
  );
}
