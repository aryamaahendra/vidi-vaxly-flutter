import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/connectivity/connectivity_provider.dart';
import 'package:my_app/core/connectivity/connectivity_source.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/network/api_client.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';
import 'package:my_app/shared/models/user.dart';

import '../../helpers/forui_test_wrapper.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakeTokenStorage extends TokenStorage {
  @override
  Future<String?> getToken() async => 'fake-token';
}

class _FakeConnectivitySource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

class _OnlineConnectivityNotifier extends ConnectivityNotifier {
  @override
  ConnectivityState build() =>
      const ConnectivityState(isDeviceOnline: true, isManualOffline: false);
}

class _AuthenticatedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => SessionAuthenticated(
    CurrentUser(
      id: 'user-1',
      email: 'staff@example.com',
      name: 'Staff',
      role: UserRole.values.first,
      status: UserStatus.values.first,
    ),
  );
}

ResponseBody _jsonResponse(Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ResponseBody _emptyPullResponse() => _jsonResponse({
  'children': <dynamic>[],
  'visits': <dynamic>[],
  'removedChildIds': <dynamic>[],
  'hasMore': false,
  'nextCursor': 'cursor-1',
  'serverTime': '2026-12-13T00:00:00Z',
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Widget buildTestApp(
    _FakeHttpClientAdapter adapter, {
    Size size = const Size(800, 900),
  }) {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    dio.httpClientAdapter = adapter;

    return ForuiTestWrapper(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        connectivityProvider.overrideWith(() => _OnlineConnectivityNotifier()),
        apiClientProvider.overrideWithValue(
          ApiClient(dio: dio, tokenStorage: _FakeTokenStorage()),
        ),
        connectivitySourceProvider.overrideWithValue(_FakeConnectivitySource()),
        sessionProvider.overrideWith(() => _AuthenticatedSessionNotifier()),
      ],
      child: const SyncConflictsScreen(),
    );
  }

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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
      final adapter = _FakeHttpClientAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          final body = options.data as Map<String, dynamic>;
          final ops = (body['operations'] as List).cast<Map<String, dynamic>>();
          pushedOps.addAll(ops);
          return _jsonResponse({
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
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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

      final adapter = _FakeHttpClientAdapter((options) async {
        return _emptyPullResponse();
      });

      await tester.pumpWidget(buildTestApp(adapter));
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
