import 'dart:convert';

import 'package:drift/drift.dart';

import 'clinical_tables.dart';

part 'app_database.g.dart';

/// Stores sync checkpoint metadata for the current authenticated user.
class SyncStates extends Table {
  @override
  String get tableName => 'sync_state';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get userId => text().unique()();
  TextColumn get cursor => text().nullable()();
  DateTimeColumn get lastSyncedAt => dateTime().nullable()();
  BoolColumn get resetPending => boolean().withDefault(const Constant(false))();
}

/// Stores queued offline clinical mutations awaiting sync with the server.
@TableIndex(
  name: 'idx_sync_outbox_user_status_seq',
  columns: {#userId, #status, #seq},
)
class SyncOutbox extends Table {
  @override
  String get tableName => 'sync_outbox';

  IntColumn get seq => integer().autoIncrement()();
  TextColumn get operationId => text().unique()();
  TextColumn get userId => text()();
  TextColumn get type => text()();
  TextColumn get targetClientId => text().nullable()();
  TextColumn get targetServerId => text().nullable()();
  IntColumn get baseVersion => integer().nullable()();
  TextColumn get payloadJson => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get errorCode => text().nullable()();
  TextColumn get errorMessage => text().nullable()();
  TextColumn get serverRecordJson => text().nullable()();
  TextColumn get existingImmunizationsJson => text().nullable()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Encrypted local SQLite database powered by Drift + SQLCipher.
@DriftDatabase(
  tables: [
    SyncStates,
    SyncOutbox,
    CachedVaccines,
    CachedReactionTypes,
    CachedWilayah,
    CachedFacilities,
    CachedPosyanduSchedules,
    CachedChildren,
    CachedVisits,
    ReadCache,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Older startup checks marked v2 databases as v1. Keep any indexes
        // already present so affected devices can reopen without a reset.
        final rows = await customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index'",
        ).get();
        final existing = rows.map((row) => row.read<String>('name')).toSet();
        for (final index in [
          idxChildrenClientId,
          idxChildrenMedicalRecordId,
          idxVisitsChildServerId,
          idxVisitsChildClientId,
          idxVisitsClientId,
          idxSyncOutboxUserStatusSeq,
        ]) {
          if (!existing.contains(index.entityName)) {
            await m.createIndex(index);
          }
        }
      }
    },
  );

  /// Returns the number of unsynced operations currently in `sync_outbox`.
  Future<int> getPendingOutboxCount() async {
    final rows = await select(syncOutbox).get();
    return rows.length;
  }

  /// Returns the `userId` associated with pending outbox items, if any.
  Future<String?> getOutboxOwnerUserId() async {
    final row = await (select(syncOutbox)..limit(1)).getSingleOrNull();
    if (row != null) return row.userId;
    final state = await (select(syncStates)..limit(1)).getSingleOrNull();
    return state?.userId;
  }

  /// Clears all local clinical tables, sync outbox, and sync checkpoint.
  Future<void> clearAllLocalData() async {
    await transaction(() async {
      await delete(syncOutbox).go();
      await delete(syncStates).go();
      await delete(cachedVaccines).go();
      await delete(cachedReactionTypes).go();
      await delete(cachedWilayah).go();
      await delete(cachedFacilities).go();
      await delete(cachedPosyanduSchedules).go();
      await delete(cachedChildren).go();
      await delete(cachedVisits).go();
      await delete(readCache).go();
    });
  }

  /// Clears synced clinical tables and checkpoint on `resetRequired: true`,
  /// while preserving `sync_outbox` and any local records referenced by it.
  Future<void> clearSyncedClinicalDataPreservingOutbox() async {
    await transaction(() async {
      final outboxRows = await select(syncOutbox).get();
      final protectedIds = <String>{};
      for (final row in outboxRows) {
        if (row.targetClientId != null) protectedIds.add(row.targetClientId!);
        if (row.targetServerId != null) protectedIds.add(row.targetServerId!);
        try {
          final payload = jsonDecode(row.payloadJson);
          if (payload is Map<String, dynamic>) {
            final childId = payload['childId'];
            if (childId is String && childId.isNotEmpty) {
              protectedIds.add(childId);
            }
            final childClientId = payload['childClientId'];
            if (childClientId is String && childClientId.isNotEmpty) {
              protectedIds.add(childClientId);
            }
          }
        } catch (_) {
          // Ignore malformed JSON payloads when collecting protected IDs.
        }
      }

      await delete(syncStates).go();
      await delete(cachedVaccines).go();
      await delete(cachedReactionTypes).go();
      await delete(cachedWilayah).go();
      await delete(cachedFacilities).go();
      await delete(cachedPosyanduSchedules).go();
      await delete(readCache).go();

      if (protectedIds.isEmpty) {
        await delete(cachedChildren).go();
        await delete(cachedVisits).go();
      } else {
        await (delete(cachedChildren)..where(
              (t) =>
                  t.localId.isNotIn(protectedIds) &
                  (t.serverId.isNull() | t.serverId.isNotIn(protectedIds)) &
                  (t.clientId.isNull() | t.clientId.isNotIn(protectedIds)),
            ))
            .go();
        await (delete(cachedVisits)..where(
              (t) =>
                  t.localId.isNotIn(protectedIds) &
                  (t.serverId.isNull() | t.serverId.isNotIn(protectedIds)) &
                  (t.clientId.isNull() | t.clientId.isNotIn(protectedIds)),
            ))
            .go();
      }
    });
  }
}
