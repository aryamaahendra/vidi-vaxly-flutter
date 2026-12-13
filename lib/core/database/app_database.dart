import 'package:drift/drift.dart';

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
@DriftDatabase(tables: [SyncStates, SyncOutbox])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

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
    });
  }
}
