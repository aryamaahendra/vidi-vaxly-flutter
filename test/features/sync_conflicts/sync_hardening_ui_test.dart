import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/connectivity/connectivity_provider.dart';
import 'package:aldol/core/database/app_database.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/sync/sync_constants.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_state.dart';
import 'package:aldol/features/home/presentation/widgets/home_connectivity_card.dart';
import 'package:aldol/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';

import '../../helpers/forui_test_wrapper.dart';
import 'conflict_flow_test_harness.dart';

class _StubSyncEngine extends SyncEngine {
  _StubSyncEngine(this._initial);
  final SyncEngineState _initial;
  bool? lastBypassBackoff;

  @override
  SyncEngineState build() => _initial;

  @override
  Future<void> syncNow({bool bypassBackoff = false}) async {
    lastBypassBackoff = bypassBackoff;
  }
}

class _OnlineConnectivity extends ConnectivityNotifier {
  @override
  ConnectivityState build() =>
      const ConnectivityState(isDeviceOnline: true, isManualOffline: false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('H3: Home Sync Now incomplete toast & bypassBackoff', () {
    testWidgets(
      'shows incomplete-sync toast when pendingCount > 0 and passes bypassBackoff: true',
      (tester) async {
        final stub = _StubSyncEngine(
          const SyncEngineState(status: SyncStatus.idle, pendingCount: 3),
        );
        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('en'),
            overrides: [
              connectivityProvider.overrideWith(_OnlineConnectivity.new),
              syncEngineProvider.overrideWith(() => stub),
            ],
            child: const HomeConnectivityCard(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('sync_now_button')));
        await tester.pumpAndSettle();

        expect(stub.lastBypassBackoff, isTrue);
        expect(
          find.text('Sync incomplete — 3 changes still pending'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'shows Sync complete toast when pendingCount == 0 and no conflicts/errors',
      (tester) async {
        final stub = _StubSyncEngine(
          const SyncEngineState(status: SyncStatus.idle, pendingCount: 0),
        );
        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('en'),
            overrides: [
              connectivityProvider.overrideWith(_OnlineConnectivity.new),
              syncEngineProvider.overrideWith(() => stub),
            ],
            child: const HomeConnectivityCard(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('sync_now_button')));
        await tester.pumpAndSettle();

        expect(stub.lastBypassBackoff, isTrue);
        expect(find.text('Sync complete.'), findsOneWidget);
      },
    );
  });

  group('H5: OutboxItemCard per-item Retry visibility', () {
    testWidgets(
      'shows Retry alongside Discard for retryable rejected rows, only Discard for INVALID_PAYLOAD and PARENT_DISCARDED',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        for (final spec in [
          ('op-retry', 'VALIDATION_ERROR'),
          ('op-invalid', 'INVALID_PAYLOAD'),
          ('op-parent', 'PARENT_DISCARDED'),
        ]) {
          await db
              .into(db.syncOutbox)
              .insert(
                SyncOutboxCompanion.insert(
                  userId: 'user-1',
                  operationId: spec.$1,
                  type: OutboxOpType.updateChild,
                  status: const Value(OutboxStatus.rejected),
                  errorCode: Value(spec.$2),
                  errorMessage: const Value('error'),
                  payloadJson: jsonEncode({'name': spec.$1}),
                ),
              );
        }

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('en'),
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              connectivityProvider.overrideWith(_OnlineConnectivity.new),
            ],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retry_outbox_op-retry')), findsOneWidget);
        expect(
          find.byKey(const Key('discard_outbox_op-retry')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('retry_outbox_op-invalid')), findsNothing);
        expect(
          find.byKey(const Key('discard_outbox_op-invalid')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('retry_outbox_op-parent')), findsNothing);
        expect(
          find.byKey(const Key('discard_outbox_op-parent')),
          findsOneWidget,
        );
      },
    );
  });

  group('M5: VersionConflictDialog null serialization', () {
    testWidgets(
      'emits null (not empty string) when keeping server null on text and numeric clearable fields',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        await db
            .into(db.cachedVisits)
            .insert(
              CachedVisitsCompanion.insert(
                localId: 'srv-visit-1',
                serverId: const Value('srv-visit-1'),
                version: const Value(1),
                rawJson: jsonEncode({
                  'id': 'srv-visit-1',
                  'temperature': 37.2,
                  'status': 'UNCOMMITTED',
                }),
              ),
            );
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-ver-visit',
                type: OutboxOpType.updateVisit,
                targetServerId: const Value('srv-visit-1'),
                baseVersion: const Value(1),
                status: const Value(OutboxStatus.conflict),
                errorCode: const Value(SyncErrorCode.versionConflict),
                errorMessage: const Value('Version mismatch'),
                serverRecordJson: Value(
                  jsonEncode({
                    'id': 'srv-visit-1',
                    'temperature': null,
                    'nik': null,
                    'version': 2,
                  }),
                ),
                payloadJson: jsonEncode({
                  'temperature': 37.2,
                  'nik': '3201010101010001',
                }),
              ),
            );

        final pushedOps = <Map<String, dynamic>>[];
        final adapter = FakeConflictHttpClientAdapter((options) async {
          if (options.path.contains('/sync/push')) {
            final ops = (options.data['operations'] as List)
                .cast<Map<String, dynamic>>();
            pushedOps.addAll(ops);
            return conflictJsonResponse({
              'results': [
                for (final op in ops)
                  {
                    'operationId': op['operationId'],
                    'status': 'applied',
                    'serverId': op['targetId'],
                    'version': 3,
                  },
              ],
            });
          }
          return emptyConflictPullResponse();
        });

        await tester.pumpWidget(buildConflictFlowTestApp(db, adapter));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('resolve_conflict_op-ver-visit')),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('version_conflict_keep_server')),
        );
        await tester.tap(find.byKey(const Key('version_conflict_keep_server')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('version_conflict_resubmit')),
        );
        await tester.tap(find.byKey(const Key('version_conflict_resubmit')));
        await tester.pumpAndSettle();

        expect(pushedOps, hasLength(1));
        final payload = pushedOps.single['payload'] as Map<String, dynamic>;
        expect(payload.containsKey('temperature'), isTrue);
        expect(payload['temperature'], isNull);
        expect(payload.containsKey('nik'), isTrue);
        expect(payload['nik'], isNull);
      },
    );
  });
}
