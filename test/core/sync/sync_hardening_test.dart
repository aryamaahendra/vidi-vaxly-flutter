import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/database/outbox_guard_service.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/network/api_client.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/sync/sync_constants.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_pull_handler.dart';
import 'package:aldol/core/sync/sync_push_handler.dart';
import 'package:aldol/core/sync/sync_push_result_processor.dart';
import 'package:aldol/core/sync/sync_state.dart';
import 'package:aldol/core/utils/uuid_utils.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_guardian_input.dart';
import 'package:aldol/shared/models/create_child_request.dart';
import 'package:aldol/shared/models/create_visit_request.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/visits_repository.dart';

import '../../helpers/fake_token_storage.dart';

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final token = options.cancelToken;
    if (token != null) {
      return Future.any([
        handler(options),
        token.whenCancel.then((e) => throw e),
      ]);
    }
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Dio _dio(HttpClientAdapter adapter) => Dio()..httpClientAdapter = adapter;

const _user = CurrentUser(
  id: 'user-1',
  name: 'Bidan Satu',
  email: 'bidan1@aldol.local',
  role: UserRole.staff,
  status: UserStatus.active,
);

class _AuthSessionNotifier extends SessionNotifier {
  _AuthSessionNotifier(this._initial);
  final SessionState _initial;

  @override
  SessionState build() => _initial;
}

class _OnlineSource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream.empty();
}

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('C2: Cross-user isolation & sync cancellation barrier', () {
    test('discardAndClearLocalData cancels and awaits in-flight pull with zero writes after wipe', () async {
      final pullStarted = Completer<void>();
      final releasePull = Completer<void>();
      CancelToken? seenToken;

      final adapter = _CallbackAdapter((options) async {
        if (options.path.contains('/sync/pull')) {
          seenToken = options.cancelToken;
          if (!pullStarted.isCompleted) pullStarted.complete();
          await releasePull.future;
          return _json({
            'hasMore': false,
            'nextCursor': 'user-a-cursor',
            'children': [
              {'id': 'user-a-child', 'fullName': 'User A Secret Child'},
            ],
          });
        }
        return _json({'results': <dynamic>[]});
      });

      final tokenStorage = FakeTokenStorage(token: 'tok-a');
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: _dio(adapter)),
          ),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          connectivitySourceProvider.overrideWithValue(_OnlineSource()),
          sessionProvider.overrideWith(
            () => _AuthSessionNotifier(const SessionAuthenticated(_user)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final syncFuture = container.read(syncEngineProvider.notifier).syncNow();
      await pullStarted.future;

      await container
          .read(outboxGuardServiceProvider)
          .discardAndClearLocalData();
      releasePull.complete();
      await syncFuture;

      expect(seenToken?.isCancelled, isTrue);
      expect(await db.select(db.cachedChildren).get(), isEmpty);
      expect(await db.select(db.syncStates).get(), isEmpty);
      // Clean abort must NOT transition to SyncStatus.error.
      expect(
        container.read(syncEngineProvider).status,
        isNot(SyncStatus.error),
      );
    });

    test('setUnauthenticated cancels active sync non-blockingly without wiping outbox', () async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-preserve',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              payloadJson: jsonEncode({'name': 'Keep Me'}),
            ),
          );

      final pullStarted = Completer<void>();
      final adapter = _CallbackAdapter((options) async {
        if (options.path.contains('/sync/pull')) {
          if (!pullStarted.isCompleted) pullStarted.complete();
          await Completer<void>().future;
        }
        return _json({
          'results': [
            {
              'operationId': 'op-preserve',
              'status': 'conflict',
              'error': {'code': 'VERSION_CONFLICT', 'message': 'x'},
            },
          ],
        });
      });

      final tokenStorage = FakeTokenStorage(token: 'tok-a');
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: _dio(adapter)),
          ),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          connectivitySourceProvider.overrideWithValue(_OnlineSource()),
          sessionProvider.overrideWith(
            () => _AuthSessionNotifier(const SessionAuthenticated(_user)),
          ),
        ],
      );
      addTearDown(container.dispose);

      final syncFuture = container.read(syncEngineProvider.notifier).syncNow();
      await pullStarted.future;

      container.read(sessionProvider.notifier).setUnauthenticated();
      await syncFuture;

      expect(await db.select(db.syncOutbox).get(), hasLength(1));
      expect(
        container.read(syncEngineProvider).status,
        SyncStatus.pausedAuthRequired,
      );
    });
  });

  test(
    'push serializes mixed operations with one authoritative target',
    () async {
      final expected = <Map<String, dynamic>>[];
      Future<void> queue(
        String type,
        Map<String, dynamic> fields, {
        String? local,
        String? server,
        String? key,
      }) async {
        final id = UuidUtils.v4();
        final version = type.startsWith('create_') ? null : 2;
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: id,
                userId: 'user-1',
                type: type,
                targetClientId: Value(local),
                targetServerId: Value(server),
                baseVersion: Value(version),
                payloadJson: jsonEncode({
                  ...fields,
                  'operationId': 'stale',
                  'type': 'stale',
                  if (type == 'update_visit' && server != null)
                    'visitClientId': local,
                }),
              ),
            );
        expected.add({
          ...fields,
          'type': type,
          'operationId': id,
          key ?? 'clientId': server ?? local,
          'baseVersion': ?version,
        });
      }

      await queue('create_child', {
        'name': 'Bayi',
        'dateOfBirth': '2025-01-01T00:00:00.000Z',
        'sex': 'FEMALE',
        'wilayahId': 'wil',
        'guardian': {'name': 'Ibu', 'relationshipType': 'MOTHER'},
      }, local: UuidUtils.v4());
      for (final reference in [
        {'childClientId': UuidUtils.v4()},
        {'childId': 'child'},
        {'childMedicalRecordId': 'MR-123'},
      ]) {
        await queue('create_visit', {
          ...reference,
          'facilityId': 'facility',
          'visitDate': '2026-01-01T00:00:00.000Z',
        }, local: UuidUtils.v4());
      }
      for (final type in ['update_child', 'update_visit', 'commit_visit']) {
        final entity = type == 'update_child' ? 'child' : 'visit';
        final fields = <String, dynamic>{
          if (type == 'update_child') 'name': 'Baru',
          if (type == 'update_visit') 'temperature': 37,
        };
        await queue(
          type,
          fields,
          local: UuidUtils.v4(),
          key: '${entity}ClientId',
        );
        await queue(
          type,
          fields,
          local: UuidUtils.v4(),
          server: 'srv-$type',
          key: '${entity}Id',
        );
      }
      final batches = <dynamic>[];
      final adapter = _CallbackAdapter((options) async {
        batches.add(options.data);
        return _json({
          'results': [
            for (final op in options.data['operations'])
              {
                'operationId': op['operationId'],
                'status': 'applied',
                'serverId': op['operationId'],
                'version': 3,
              },
          ],
        });
      });
      await SyncPushHandler.runPush(db, _dio(adapter), 'user-1');
      expect(batches.single['operations'], expected);
    },
  );

  group('H2: Strict FIFO same-target batching barrier', () {
    test('splits update_visit + commit_visit for same visit into separate batches while batching unrelated ops', () async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v1-update',
              userId: 'user-1',
              type: OutboxOpType.updateVisit,
              targetServerId: const Value('srv-v1'),
              baseVersion: const Value(1),
              payloadJson: jsonEncode({'temperature': 36.8}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-v1-commit',
              userId: 'user-1',
              type: OutboxOpType.commitVisit,
              targetServerId: const Value('srv-v1'),
              baseVersion: const Value(1),
              payloadJson: jsonEncode({}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-c2-update',
              userId: 'user-1',
              type: OutboxOpType.updateChild,
              targetServerId: const Value('srv-c2'),
              baseVersion: const Value(1),
              payloadJson: jsonEncode({'name': 'Other Child'}),
            ),
          );

      final batches = <List<Map<String, dynamic>>>[];
      final adapter = _CallbackAdapter((options) async {
        final ops = (options.data['operations'] as List)
            .cast<Map<String, dynamic>>();
        batches.add(ops);
        return _json({
          'results': [
            for (final op in ops)
              {
                'operationId': op['operationId'],
                'status': 'applied',
                'serverId': op['visitId'] ?? op['childId'],
                'version': 2,
              },
          ],
        });
      });

      await SyncPushHandler.runPush(db, _dio(adapter), 'user-1');

      expect(batches.length, 2);
      expect(batches.first.single['visitId'], 'srv-v1');
      expect(batches.first.single['temperature'], 36.8);
      expect(batches.last.first['visitId'], 'srv-v1');
      expect(batches.last.last['childId'], 'srv-c2');
      expect(batches.last.last['name'], 'Other Child');
      expect(batches[0].map((o) => o['operationId']), ['op-v1-update']);
      expect(batches[1].map((o) => o['operationId']), [
        'op-v1-commit',
        'op-c2-update',
      ]);
      // Version bumped to 2 after first batch response.
      expect(batches[1][0]['baseVersion'], 2);
    });
  });

  group('H3: Auto-retry timer & bypassBackoff', () {
    test('schedules auto-retry timer after backoff and syncNow(bypassBackoff: true) clears delay immediately', () async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-retry-me',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              payloadJson: jsonEncode({'name': 'Delayed Child'}),
              nextRetryAt: Value(
                DateTime.now().add(const Duration(minutes: 5)),
              ),
            ),
          );

      var pushCalls = 0;
      final adapter = _CallbackAdapter((options) async {
        if (options.path.contains('/sync/push')) {
          pushCalls++;
          return _json({
            'results': [
              {
                'operationId': 'op-retry-me',
                'status': 'applied',
                'serverId': 'srv-1',
                'version': 1,
              },
            ],
          });
        }
        return _json({'hasMore': false});
      });

      final tokenStorage = FakeTokenStorage(token: 'tok-1');
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: _dio(adapter)),
          ),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          connectivitySourceProvider.overrideWithValue(_OnlineSource()),
          sessionProvider.overrideWith(
            () => _AuthSessionNotifier(const SessionAuthenticated(_user)),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Without bypassBackoff, delayed row is skipped.
      await container.read(syncEngineProvider.notifier).syncNow();
      expect(pushCalls, 0);

      // With bypassBackoff, nextRetryAt is cleared and row pushes immediately.
      await container
          .read(syncEngineProvider.notifier)
          .syncNow(bypassBackoff: true);
      expect(pushCalls, 1);
      expect(await db.select(db.syncOutbox).get(), isEmpty);
    });

    test(
      'auto-retry timer fires automatically when nextRetryAt expires',
      () async {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                operationId: 'op-auto-timer',
                userId: 'user-1',
                type: OutboxOpType.createChild,
                payloadJson: jsonEncode({'name': 'Auto Retry Child'}),
                nextRetryAt: Value(
                  DateTime.now().add(const Duration(milliseconds: 120)),
                ),
              ),
            );

        final pushed = Completer<void>();
        final adapter = _CallbackAdapter((options) async {
          if (options.path.contains('/sync/push')) {
            if (!pushed.isCompleted) pushed.complete();
            return _json({
              'results': [
                {
                  'operationId': 'op-auto-timer',
                  'status': 'applied',
                  'serverId': 'srv-auto',
                  'version': 1,
                },
              ],
            });
          }
          return _json({'hasMore': false});
        });

        final tokenStorage = FakeTokenStorage(token: 'tok-1');
        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(
              ApiClient(tokenStorage: tokenStorage, dio: _dio(adapter)),
            ),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            connectivitySourceProvider.overrideWithValue(_OnlineSource()),
            sessionProvider.overrideWith(
              () => _AuthSessionNotifier(const SessionAuthenticated(_user)),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(syncEngineProvider.notifier).hydrateFromDb();
        await pushed.future.timeout(const Duration(seconds: 2));
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(await db.select(db.syncOutbox).get(), isEmpty);
      },
    );
  });

  group(
    'H5: Batch 400/422 bisection, 403 backoff, and retryable rejections',
    () {
      test('bisects 400 batch to reject only the poison-pill op while applying valid siblings', () async {
        for (final id in ['op-1', 'op-poison', 'op-3']) {
          await db
              .into(db.syncOutbox)
              .insert(
                SyncOutboxCompanion.insert(
                  operationId: id,
                  userId: 'user-1',
                  type: OutboxOpType.createChild,
                  targetClientId: Value('cli-$id'),
                  payloadJson: jsonEncode({'name': id}),
                ),
              );
        }

        final adapter = _CallbackAdapter((options) async {
          final ops = (options.data['operations'] as List)
              .cast<Map<String, dynamic>>();
          if (ops.any((o) => o['operationId'] == 'op-poison')) {
            return _json({
              'error': {'message': 'Poison pill rejected'},
            }, status: 422);
          }
          return _json({
            'results': [
              for (final op in ops)
                {
                  'operationId': op['operationId'],
                  'status': 'applied',
                  'serverId': 'srv-${op['operationId']}',
                  'version': 1,
                },
            ],
          });
        });

        await SyncPushHandler.runPush(db, _dio(adapter), 'user-1');

        final remaining = await db.select(db.syncOutbox).get();
        expect(remaining.map((r) => r.operationId), ['op-poison']);
        expect(remaining.single.status, OutboxStatus.rejected);
        expect(remaining.single.errorMessage, 'Poison pill rejected');
      });

      test(
        'treats HTTP 403 as retryable backoff instead of rejecting batch',
        () async {
          await db
              .into(db.syncOutbox)
              .insert(
                SyncOutboxCompanion.insert(
                  operationId: 'op-403',
                  userId: 'user-1',
                  type: OutboxOpType.createChild,
                  payloadJson: jsonEncode({'name': 'Forbidden Once'}),
                ),
              );

          final adapter = _CallbackAdapter((options) async {
            return _json({
              'error': {'message': 'Temporary forbidden'},
            }, status: 403);
          });

          await expectLater(
            () => SyncPushHandler.runPush(db, _dio(adapter), 'user-1'),
            throwsA(isA<DioException>()),
          );

          final row = await db.select(db.syncOutbox).getSingle();
          expect(row.status, OutboxStatus.pending);
          expect(row.retryCount, 1);
          expect(row.nextRetryAt, isNotNull);
        },
      );

      test('retryOutbox resets retryable rejected rows but leaves INVALID_PAYLOAD and PARENT_DISCARDED alone', () async {
        for (final spec in [
          ('op-retryable', OutboxStatus.rejected, null),
          ('op-422', OutboxStatus.rejected, 'VALIDATION_ERROR'),
          ('op-bad-json', OutboxStatus.rejected, 'INVALID_PAYLOAD'),
          ('op-parent-gone', OutboxStatus.rejected, 'PARENT_DISCARDED'),
        ]) {
          await db
              .into(db.syncOutbox)
              .insert(
                SyncOutboxCompanion.insert(
                  operationId: spec.$1,
                  userId: 'user-1',
                  type: OutboxOpType.createChild,
                  status: Value(spec.$2),
                  errorCode: Value(spec.$3),
                  payloadJson: jsonEncode({'name': spec.$1}),
                ),
              );
        }

        final pushedIds = <String>[];
        final adapter = _CallbackAdapter((options) async {
          if (options.path.contains('/sync/push')) {
            final ops = (options.data['operations'] as List)
                .cast<Map<String, dynamic>>();
            pushedIds.addAll(ops.map((o) => o['operationId'] as String));
            return _json({
              'results': [
                for (final op in ops)
                  {
                    'operationId': op['operationId'],
                    'status': 'applied',
                    'serverId': 'srv-${op['operationId']}',
                    'version': 1,
                  },
              ],
            });
          }
          return _json({'hasMore': false});
        });

        final tokenStorage = FakeTokenStorage(token: 'tok-1');
        final container = ProviderContainer(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            apiClientProvider.overrideWithValue(
              ApiClient(tokenStorage: tokenStorage, dio: _dio(adapter)),
            ),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            connectivitySourceProvider.overrideWithValue(_OnlineSource()),
            sessionProvider.overrideWith(
              () => _AuthSessionNotifier(const SessionAuthenticated(_user)),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container.read(syncEngineProvider.notifier).retryOutbox();

        expect(pushedIds, containsAll(['op-retryable', 'op-422']));
        final remaining = await db.select(db.syncOutbox).get();
        expect(remaining.map((r) => r.operationId).toSet(), {
          'op-bad-json',
          'op-parent-gone',
        });
      });
    },
  );

  group('M1: Corrupt payload resilience in visit push results', () {
    test('skips unrelated corrupt outbox row without rolling back create_visit success', () async {
      await db
          .into(db.cachedVisits)
          .insert(
            CachedVisitsCompanion.insert(
              localId: 'cli-v1',
              clientId: const Value('cli-v1'),
              rawJson: jsonEncode({'id': 'cli-v1', 'status': 'UNCOMMITTED'}),
            ),
          );
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              operationId: 'op-corrupt',
              userId: 'user-1',
              type: OutboxOpType.createChild,
              status: const Value(OutboxStatus.rejected),
              errorCode: const Value('INVALID_PAYLOAD'),
              payloadJson: '{not json',
            ),
          );
      final visitOp = await db
          .into(db.syncOutbox)
          .insertReturning(
            SyncOutboxCompanion.insert(
              operationId: 'op-v1',
              userId: 'user-1',
              type: OutboxOpType.createVisit,
              targetClientId: const Value('cli-v1'),
              payloadJson: jsonEncode({'visitClientId': 'cli-v1'}),
            ),
          );

      await SyncPushResultProcessor.processResults(
        db,
        [visitOp],
        [
          {
            'operationId': 'op-v1',
            'status': 'applied',
            'serverId': 'srv-v1',
            'version': 2,
          },
        ],
      );

      final visit = await (db.select(
        db.cachedVisits,
      )..where((t) => t.localId.equals('cli-v1'))).getSingle();
      expect(visit.serverId, 'srv-v1');
      expect(visit.version, 2);
      expect(
        await (db.select(
          db.syncOutbox,
        )..where((t) => t.operationId.equals('op-v1'))).getSingleOrNull(),
        isNull,
      );
    });
  });

  group('M2: Per-page pull checkpointing & incomplete pull result', () {
    test(
      'checkpoints cursor after page 1 before mid-pull failure on page 2',
      () async {
        var call = 0;
        final adapter = _CallbackAdapter((options) async {
          call++;
          if (call == 1) {
            return _json({
              'hasMore': true,
              'nextCursor': 'cursor-page-1',
              'children': [
                {'id': 'c1', 'fullName': 'Child 1'},
              ],
            });
          }
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        });

        await expectLater(
          () => SyncPullHandler.runPull(db, _dio(adapter), 'user-1'),
          throwsA(isA<DioException>()),
        );

        final state = await (db.select(
          db.syncStates,
        )..where((t) => t.userId.equals('user-1'))).getSingle();
        expect(state.cursor, 'cursor-page-1');
        expect(state.lastSyncedAt, isNull);
      },
    );

    test('preserves prior lastSyncedAt and reports incomplete error on stagnant cursor', () async {
      final prior = DateTime.utc(2026, 12, 1, 10);
      await db
          .into(db.syncStates)
          .insert(
            SyncStatesCompanion.insert(
              userId: 'user-1',
              cursor: const Value('stuck-cur'),
              lastSyncedAt: Value(prior),
            ),
          );

      final adapter = _CallbackAdapter((options) async {
        return _json({
          'hasMore': true,
          'nextCursor': 'stuck-cur',
          'children': <dynamic>[],
        });
      });

      final tokenStorage = FakeTokenStorage(token: 'tok-1');
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(
            ApiClient(tokenStorage: tokenStorage, dio: _dio(adapter)),
          ),
          tokenStorageProvider.overrideWithValue(tokenStorage),
          connectivitySourceProvider.overrideWithValue(_OnlineSource()),
          sessionProvider.overrideWith(
            () => _AuthSessionNotifier(const SessionAuthenticated(_user)),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(syncEngineProvider.notifier).hydrateFromDb();
      await container.read(syncEngineProvider.notifier).syncNow();

      expect(container.read(syncEngineProvider).status, SyncStatus.error);
      expect(container.read(syncEngineProvider).lastSyncedAt?.toUtc(), prior);
      final dbState = await (db.select(
        db.syncStates,
      )..where((t) => t.userId.equals('user-1'))).getSingle();
      expect(dbState.lastSyncedAt?.toUtc(), prior);
    });
  });

  group('M4: Unauthenticated enqueue guard', () {
    test(
      'rejects offline child and visit enqueues when userId is empty',
      () async {
        final tokenStorage = FakeTokenStorage();
        final client = ApiClient(
          tokenStorage: tokenStorage,
          dio: _dio(_CallbackAdapter((_) async => _json({}))),
        );
        final childrenRepo = ChildrenRepository(
          apiClient: client,
          db: db,
          isEffectivelyOnline: () => false,
          currentUserId: () => '',
        );
        final visitsRepo = VisitsRepository(
          apiClient: client,
          db: db,
          isEffectivelyOnline: () => false,
          currentUserId: () => '',
        );

        await expectLater(
          () => childrenRepo.createChild(
            CreateChildRequest(
              name: 'No User Child',
              dateOfBirth: DateTime.utc(2025, 1, 1),
              sex: ChildSex.male,
              wilayahId: 'w-1',
              guardian: const ChildGuardianInput(
                name: 'Guardian',
                nik: '3201010101010001',
                phone: '08123456789',
                wilayahId: 'w-1',
                relationshipType: ChildRelationshipType.mother,
              ),
            ),
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.unauthorized,
            ),
          ),
        );

        await expectLater(
          () => visitsRepo.createVisit(
            CreateVisitRequest(
              childId: 'c1',
              facilityId: 'f1',
              visitDate: DateTime.utc(2026, 1, 1),
            ),
            idempotencyKey: 'idem-unauth-1',
          ),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              AppErrorCode.unauthorized,
            ),
          ),
        );

        expect(await db.select(db.syncOutbox).get(), isEmpty);
      },
    );
  });
}
