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

/// Encrypted local SQLite database powered by Drift + SQLCipher.
@DriftDatabase(tables: [SyncStates])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;
}
