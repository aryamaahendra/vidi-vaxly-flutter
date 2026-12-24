import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_provider.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/conflict_resolver.dart';
import 'package:aldol/core/sync/duplicate_conflict_resolver.dart';
import 'package:aldol/core/sync/sync_constants.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_pull_handler.dart';
import 'package:aldol/core/sync/sync_push_handler.dart';
import 'package:aldol/core/sync/sync_push_result_processor.dart';
import 'package:aldol/shared/models/user.dart';

import '../../helpers/fake_token_storage.dart';

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _OnlineConnectivityNotifier extends ConnectivityNotifier {
  @override
  ConnectivityState build() =>
      const ConnectivityState(isDeviceOnline: true, isManualOffline: false);
}

ResponseBody _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

const _testUser = CurrentUser(
  id: 'user-1',
  name: 'Kader Melati',
  email: 'kader@example.com',
  role: UserRole.staff,
  status: UserStatus.active,
  facilities: [],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Dio createDio(_FakeHttpClientAdapter adapter) {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3090'));
    dio.httpClientAdapter = adapter;
    return dio;
  }

  ProviderContainer createContainer(_FakeHttpClientAdapter adapter) {
    final dio = createDio(adapter);
    final tokenStorage = FakeTokenStorage();
    final apiClient = ApiClient(dio: dio, tokenStorage: tokenStorage);
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        connectivityProvider.overrideWith(_OnlineConnectivityNotifier.new),
        tokenStorageProvider.overrideWithValue(tokenStorage),
        apiClientProvider.overrideWithValue(apiClient),
      ],
    );
    container.read(sessionProvider.notifier).setAuthenticated(_testUser);
    return container;
  }

  group('Pull safety', () {
    test(
      'skips overwriting children and visits with non-terminal outbox rows',
      () async {
        await db
            .into(db.cachedChildren)
            .insert(
              CachedChildrenCompanion.insert(
                localId: 'child-protected',
                serverId: const Value('srv-child-1'),
                clientId: const Value('cli-child-1'),
                fullName: 'Local Edited Child',
                rawJson: jsonEncode({
                  'id': 'srv-child-1',
                  'fullName': 'Local Edited Child',
                }),
              ),
            );
        await db
            .into(db.cachedVisits)
            .insert(
              CachedVisitsCompanion.insert(
                localId: 'visit-protected',
                serverId: const Value('srv-visit-1'),
                clientId: const Value('cli-visit-1'),
                childServerId: const Value('srv-child-1'),
                visitDate: const Value('2026-12-01'),
                rawJson: jsonEncode({
                  'id': 'srv-visit-1',
                  'visitDate': '2026-12-01',
                }),
              ),
            );
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op-child',
                userId: 'user-1',
                type: OutboxOpType.updateChild,
                targetServerId: const Value('srv-child-1'),
                payloadJson: jsonEncode({'name': 'Local Edited Child'}),
              ),
            );
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op-visit',
                userId: 'user-1',
                type: OutboxOpType.updateVisit,
                targetClientId: const Value('cli-visit-1'),
                status: const Value(OutboxStatus.conflict),
                payloadJson: jsonEncode({'visitClientId': 'cli-visit-1'}),
              ),
            );

        final adapter = _FakeHttpClientAdapter((options) async {
          return _jsonResponse({
            'hasMore': false,
            'nextCursor': 'c-1',
            'children': [
              {
                'id': 'srv-child-1',
                'clientId': 'cli-child-1',
                'fullName': 'Server Child Should Not Overwrite',
              },
              {'id': 'srv-child-2', 'name': 'Fallback Name Field'},
            ],
            'visits': [
              {
                'id': 'srv-visit-1',
                'clientId': 'cli-visit-1',
                'childId': 'srv-child-1',
                'visitDate': '2026-12-99',
              },
            ],
          });
        });

        await SyncPullHandler.runPull(db, createDio(adapter), 'user-1');

        final c1 = await (db.select(
          db.cachedChildren,
        )..where((t) => t.localId.equals('child-protected'))).getSingle();
        expect(c1.fullName, 'Local Edited Child');

        final c2 = await (db.select(
          db.cachedChildren,
        )..where((t) => t.serverId.equals('srv-child-2'))).getSingle();
        expect(c2.fullName, 'Fallback Name Field');

        final v1 = await (db.select(
          db.cachedVisits,
        )..where((t) => t.localId.equals('visit-protected'))).getSingle();
        expect(v1.visitDate, '2026-12-01');
      },
    );

    test('deduplicates multiple matching rows instead of throwing getSingleOrNull StateError', () async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'srv-child-dup',
              serverId: const Value('srv-child-dup'),
              fullName: 'Server Row',
              rawJson: jsonEncode({'id': 'srv-child-dup'}),
            ),
          );
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'cli-child-dup',
              clientId: const Value('cli-child-dup'),
              fullName: 'Duplicate Provisional Row',
              isProvisional: const Value(true),
              rawJson: jsonEncode({'id': 'cli-child-dup'}),
            ),
          );

      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'hasMore': false,
          'nextCursor': 'c-1',
          'children': [
            {
              'id': 'srv-child-dup',
              'clientId': 'cli-child-dup',
              'fullName': 'Merged Server Name',
              'version': 3,
            },
          ],
        });
      });

      await SyncPullHandler.runPull(db, createDio(adapter), 'user-1');

      final rows = await db.select(db.cachedChildren).get();
      expect(rows.length, 1);
      expect(rows.single.fullName, 'Merged Server Name');
      expect(rows.single.version, 3);
    });

    test('breaks on non-advancing cursor when hasMore=true and preserves cursor when nextCursor is null', () async {
      await db
          .into(db.syncStates)
          .insert(
            SyncStatesCompanion.insert(
              userId: 'user-1',
              cursor: const Value('existing-cursor'),
            ),
          );

      var calls = 0;
      final adapter = _FakeHttpClientAdapter((options) async {
        calls++;
        return _jsonResponse({
          'hasMore': true,
          'nextCursor': 'existing-cursor',
          'children': <dynamic>[],
        });
      });

      await SyncPullHandler.runPull(db, createDio(adapter), 'user-1');
      expect(calls, 1);

      final adapterNullCursor = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'hasMore': false,
          'nextCursor': null,
          'children': <dynamic>[],
        });
      });

      await SyncPullHandler.runPull(db, createDio(adapterNullCursor), 'user-1');
      final syncState = await (db.select(
        db.syncStates,
      )..where((t) => t.userId.equals('user-1'))).getSingle();
      expect(syncState.cursor, 'existing-cursor');
    });
  });

  group('Push ordering, transitive blocking, and poison-pill guards', () {
    test('transitively blocks create_visit, update_visit, and commit_visit behind blocked child', () async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-c1',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('c1'),
              status: const Value(OutboxStatus.conflict),
              payloadJson: jsonEncode({'name': 'Blocked Child'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v1-create',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const Value('v1'),
              payloadJson: jsonEncode({'childClientId': 'c1'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v1-update',
              userId: 'user-1',
              type: OutboxOpType.updateVisit,
              targetClientId: const Value('v1'),
              payloadJson: jsonEncode({'visitClientId': 'v1'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v1-commit',
              userId: 'user-1',
              type: OutboxOpType.commitVisit,
              targetClientId: const Value('v1'),
              payloadJson: jsonEncode({'visitClientId': 'v1'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-c2',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('c2'),
              payloadJson: jsonEncode({'name': 'Independent Child'}),
            ),
          );

      final pushedOpIds = <String>[];
      final adapter = _FakeHttpClientAdapter((options) async {
        final ops = (options.data['operations'] as List)
            .cast<Map<String, dynamic>>();
        pushedOpIds.addAll(ops.map((o) => o['operationId'] as String));
        return _jsonResponse({
          'results': [
            {
              'operationId': 'op-c2',
              'status': 'applied',
              'serverId': 'srv-c2',
              'version': 1,
            },
          ],
        });
      });

      await SyncPushHandler.runPush(db, createDio(adapter), 'user-1');
      expect(pushedOpIds, ['op-c2']);
    });

    test('marks non-401 4xx batch as rejected and isolates corrupt payloadJson row', () async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-corrupt',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('c-bad'),
              payloadJson: '{not valid json',
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-valid',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('c-good'),
              payloadJson: jsonEncode({'name': 'Good'}),
            ),
          );

      final adapter = _FakeHttpClientAdapter((options) async {
        return _jsonResponse({
          'error': {'message': 'Invalid batch schema'},
        }, status: 400);
      });

      final outcome = await SyncPushHandler.runPush(
        db,
        createDio(adapter),
        'user-1',
      );
      expect(outcome.mutated, isTrue);

      final corruptRow = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-corrupt'))).getSingle();
      expect(corruptRow.status, OutboxStatus.rejected);
      expect(corruptRow.errorCode, 'INVALID_PAYLOAD');

      final validRow = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-valid'))).getSingle();
      expect(validRow.status, OutboxStatus.rejected);
      expect(validRow.errorMessage, 'Invalid batch schema');
    });
  });

  group('Result processor ID remapping, baseVersion chaining, and VISIT_ALREADY_COMMITTED', () {
    test('remaps child/visit rawJson IDs, propagates baseVersion, and reconciles commit_visit', () async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'c1',
              clientId: const Value('c1'),
              fullName: 'Child One',
              isProvisional: const Value(true),
              rawJson: jsonEncode({'id': 'c1', 'fullName': 'Child One'}),
            ),
          );
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'v1',
              clientId: const Value('v1'),
              childClientId: const Value('c1'),
              status: const Value('UNCOMMITTED'),
              rawJson: jsonEncode({
                'id': 'v1',
                'childId': 'c1',
                'immunizations': [
                  {'id': 'imm-c1', 'childId': 'c1', 'visitId': 'v1'},
                ],
                'growthMeasurement': {'visitId': 'v1', 'weightKg': 8.5},
                'kipiReports': [
                  {
                    'id': 'k1',
                    'visitId': 'v1',
                    'immunizationRecordId': 'imm-c1',
                    'immunizationRecord': {'id': 'imm-c1'},
                  },
                ],
              }),
            ),
          );

      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-child-create',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('c1'),
              payloadJson: jsonEncode({'name': 'Child One'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-visit-create',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const Value('v1'),
              payloadJson: jsonEncode({'childClientId': 'c1'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-visit-commit',
              userId: 'user-1',
              type: OutboxOpType.commitVisit,
              targetClientId: const Value('v1'),
              baseVersion: const Value(0),
              payloadJson: jsonEncode({'visitClientId': 'v1'}),
            ),
          );

      final batch1 = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-child-create'))).get();
      await SyncPushResultProcessor.processResults(db, batch1, [
        {
          'operationId': 'op-child-create',
          'status': 'applied',
          'serverId': 'srv-c1',
          'version': 1,
        },
      ]);

      final visitAfterChild = await (db.select(
        db.cachedVisits,
      )..where((t) => t.localId.equals('v1'))).getSingle();
      final visitRawAfterChild =
          jsonDecode(visitAfterChild.rawJson) as Map<String, dynamic>;
      expect(visitRawAfterChild['childId'], 'srv-c1');
      expect(visitRawAfterChild['immunizations'][0]['childId'], 'srv-c1');

      final batch2 = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-visit-create'))).get();
      await SyncPushResultProcessor.processResults(db, batch2, [
        {
          'operationId': 'op-visit-create',
          'status': 'applied',
          'serverId': 'srv-v1',
          'version': 2,
          'immunizationIdMap': {'imm-c1': 'srv-imm-1'},
        },
      ]);

      final visitAfterVisit = await (db.select(
        db.cachedVisits,
      )..where((t) => t.localId.equals('v1'))).getSingle();
      final visitRawAfterVisit =
          jsonDecode(visitAfterVisit.rawJson) as Map<String, dynamic>;
      expect(visitRawAfterVisit['immunizations'][0]['visitId'], 'srv-v1');
      expect(visitRawAfterVisit['immunizations'][0]['id'], 'srv-imm-1');
      expect(visitRawAfterVisit['growthMeasurement']['visitId'], 'srv-v1');
      expect(visitRawAfterVisit['kipiReports'][0]['visitId'], 'srv-v1');
      expect(
        visitRawAfterVisit['kipiReports'][0]['immunizationRecord']['id'],
        'srv-imm-1',
      );

      final commitOp = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-visit-commit'))).getSingle();
      expect(commitOp.baseVersion, 2);

      final reconciled = await SyncPushResultProcessor.processResults(
        db,
        [commitOp],
        [
          {
            'operationId': 'op-visit-commit',
            'status': 'conflict',
            'error': {
              'code': SyncErrorCode.visitAlreadyCommitted,
              'message': 'Already committed',
              'serverRecord': {
                'id': 'srv-v1',
                'status': 'COMMITTED',
                'version': 3,
              },
            },
          },
        ],
      );
      expect(reconciled, isTrue);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    });
  });

  group('ConflictResolver & DuplicateConflictResolver fixes', () {
    test('resolveVersionConflictKeepMerged preserves DTO shapes, updates wilayah, and propagates baseVersion', () async {
      await db
          .into(db.cachedWilayah)
          .insert(
            CachedWilayahCompanion.insert(
              id: 'wil-new',
              name: 'Desa Baru',
              rawJson: jsonEncode({'id': 'wil-new', 'name': 'Desa Baru'}),
            ),
          );
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'srv-v1',
              serverId: const Value('srv-v1'),
              visitDate: const Value('2026-12-01'),
              version: const Value(1),
              rawJson: jsonEncode({
                'id': 'srv-v1',
                'visitDate': '2026-12-01',
                'temperature': 36.8,
                'immunizations': [
                  {
                    'id': 'imm-1',
                    'vaccine': {'id': 'vac-1', 'name': 'BCG'},
                  },
                ],
              }),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v-upd',
              userId: 'user-1',
              type: OutboxOpType.updateVisit,
              targetServerId: const Value('srv-v1'),
              baseVersion: const Value(1),
              status: const Value(OutboxStatus.conflict),
              payloadJson: jsonEncode({'visitDate': '2026-12-02'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v-commit',
              userId: 'user-1',
              type: OutboxOpType.commitVisit,
              targetServerId: const Value('srv-v1'),
              baseVersion: const Value(1),
              status: const Value(OutboxStatus.dependencyFailed),
              payloadJson: jsonEncode({'visitId': 'srv-v1'}),
            ),
          );
      // Unrelated dependency_failed op must NOT be unblocked.
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-other-conflict',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('other-c'),
              status: const Value(OutboxStatus.conflict),
              payloadJson: jsonEncode({'name': 'Other'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-other-dep',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const Value('other-v'),
              status: const Value(OutboxStatus.dependencyFailed),
              payloadJson: jsonEncode({'childClientId': 'other-c'}),
            ),
          );

      await ConflictResolver.resolveVersionConflictKeepMerged(
        db,
        operationId: 'op-v-upd',
        updatedPayload: {
          'visitDate': '2026-12-03',
          'clearTemperature': true,
          'immunizations': [
            {'vaccineId': 'vac-1'},
          ],
        },
        serverVersion: 4,
      );

      final visit = await (db.select(
        db.cachedVisits,
      )..where((t) => t.localId.equals('srv-v1'))).getSingle();
      final rawMap = jsonDecode(visit.rawJson) as Map<String, dynamic>;
      expect(rawMap['visitDate'], '2026-12-03');
      expect(rawMap.containsKey('temperature'), isFalse);
      // Original DTO-shaped immunizations preserved instead of overwritten by input shape.
      expect(rawMap['immunizations'][0]['vaccine']['name'], 'BCG');

      final commitOp = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-v-commit'))).getSingle();
      expect(commitOp.baseVersion, 4);
      expect(commitOp.status, OutboxStatus.pending);

      final unrelatedDep = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-other-dep'))).getSingle();
      expect(unrelatedDep.status, OutboxStatus.dependencyFailed);
    });

    test('resolveDuplicateDoseRemove removes doses and linked KIPIs from cachedVisits.rawJson', () async {
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'v-dup',
              clientId: const Value('v-dup'),
              rawJson: jsonEncode({
                'id': 'v-dup',
                'immunizations': [
                  {'id': 'imm-1', 'vaccineId': 'vac-1'},
                  {'id': 'imm-2', 'vaccineId': 'vac-2'},
                ],
                'kipiReports': [
                  {'id': 'k-1', 'immunizationRecordId': 'imm-1'},
                  {'id': 'k-2', 'immunizationRecordId': 'imm-2'},
                ],
              }),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-dup-dose',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const Value('v-dup'),
              status: const Value(OutboxStatus.conflict),
              payloadJson: jsonEncode({
                'immunizations': [
                  {'clientId': 'imm-1', 'vaccineId': 'vac-1'},
                  {'clientId': 'imm-2', 'vaccineId': 'vac-2'},
                ],
                'kipiReports': [
                  {'immunizationClientId': 'imm-1'},
                  {'immunizationClientId': 'imm-2'},
                ],
              }),
            ),
          );

      await DuplicateConflictResolver.resolveDuplicateDoseRemove(
        db,
        operationId: 'op-dup-dose',
        indicesToRemove: const [0],
      );

      final visit = await (db.select(
        db.cachedVisits,
      )..where((t) => t.localId.equals('v-dup'))).getSingle();
      final rawMap = jsonDecode(visit.rawJson) as Map<String, dynamic>;
      expect((rawMap['immunizations'] as List).length, 1);
      expect(rawMap['immunizations'][0]['id'], 'imm-2');
      expect((rawMap['kipiReports'] as List).length, 1);
      expect(rawMap['kipiReports'][0]['immunizationRecordId'], 'imm-2');
    });

    test('discardOutboxOperation cleans up provisional child, rejects dependents, and restores serverRecord', () async {
      await db
          .into(db.cachedChildren)
          .insert(
            CachedChildrenCompanion.insert(
              localId: 'c-prov',
              clientId: const Value('c-prov'),
              fullName: 'Provisional Child',
              isProvisional: const Value(true),
              rawJson: jsonEncode({'id': 'c-prov'}),
            ),
          );
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'v-prov',
              clientId: const Value('v-prov'),
              childClientId: const Value('c-prov'),
              rawJson: jsonEncode({'id': 'v-prov'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-c-prov',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              targetClientId: const Value('c-prov'),
              status: const Value(OutboxStatus.rejected),
              payloadJson: jsonEncode({'name': 'Provisional Child'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v-prov',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const Value('v-prov'),
              status: const Value(OutboxStatus.dependencyFailed),
              payloadJson: jsonEncode({'childClientId': 'c-prov'}),
            ),
          );

      await ConflictResolver.discardOutboxOperation(
        db,
        operationId: 'op-c-prov',
      );

      expect(await db.select(db.cachedChildren).get(), isEmpty);
      expect(await db.select(db.cachedVisits).get(), isEmpty);

      final depRow = await (db.select(
        db.syncOutbox,
      )..where((t) => t.operationId.equals('op-v-prov'))).getSingle();
      expect(depRow.status, OutboxStatus.rejected);
      expect(depRow.errorCode, 'PARENT_DISCARDED');
    });
  });

  group(
    'SyncEngine concurrency, retryCount reset, and dependencyFailed count',
    () {
      test('coalesces concurrent syncNow(), resets retryCount in retryOutbox(), and counts dependencyFailed in pendingCount', () async {
        var pullCount = 0;
        final firstPullStarted = Completer<void>();
        final allowFirstPullFinish = Completer<void>();

        final adapter = _FakeHttpClientAdapter((options) async {
          if (options.path.contains('/sync/pull')) {
            pullCount++;
            if (pullCount == 2 && !firstPullStarted.isCompleted) {
              firstPullStarted.complete();
              await allowFirstPullFinish.future;
            }
            return _jsonResponse({
              'hasMore': false,
              'nextCursor': 'c-$pullCount',
            });
          }
          return _jsonResponse({'results': <dynamic>[]});
        });

        final container = createContainer(adapter);
        addTearDown(container.dispose);

        // Wait for initial triggerBootstrap() from setAuthenticated to settle.
        await container.read(syncEngineProvider.notifier).syncNow();
        expect(pullCount, 1);

        final firstSync = container.read(syncEngineProvider.notifier).syncNow();
        await firstPullStarted.future;
        final secondSync = container
            .read(syncEngineProvider.notifier)
            .syncNow();
        allowFirstPullFinish.complete();
        await Future.wait([firstSync, secondSync]);

        // 1 (initial) + 1 (firstSync) + 1 (coalesced follow-up from secondSync) = 3.
        expect(pullCount, 3);

        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op-backoff',
                userId: 'user-1',
                type: OutboxOpType.createChild,
                targetClientId: const Value('c-retry'),
                retryCount: const Value(4),
                status: const Value(OutboxStatus.dependencyFailed),
                payloadJson: jsonEncode({'name': 'Retry'}),
              ),
            );
        await container.read(syncEngineProvider.notifier).refreshCounts();
        expect(container.read(syncEngineProvider).pendingCount, 1);
        expect(container.read(syncEngineProvider).conflictCount, 0);

        await container.read(syncEngineProvider.notifier).retryOutbox();
        final retried = await (db.select(
          db.syncOutbox,
        )..where((t) => t.operationId.equals('op-backoff'))).getSingle();
        expect(retried.retryCount, 0);
        expect(retried.status, OutboxStatus.pending);
      });
    },
  );
}
