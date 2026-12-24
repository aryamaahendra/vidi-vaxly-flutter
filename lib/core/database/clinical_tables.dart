import 'package:drift/drift.dart';

/// Cached vaccine catalog entries synced from `/api/v1/sync/pull`.
class CachedVaccines extends Table {
  @override
  String get tableName => 'vaccines';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached KIPI reaction type catalog entries.
class CachedReactionTypes extends Table {
  @override
  String get tableName => 'reaction_types';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached Indonesian administrative region (Wilayah) entries.
class CachedWilayah extends Table {
  @override
  String get tableName => 'wilayah';

  TextColumn get id => text()();
  TextColumn get parentId => text().nullable()();
  TextColumn get level => text().nullable()();
  TextColumn get name => text()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached health facility entries.
class CachedFacilities extends Table {
  @override
  String get tableName => 'facilities';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached Posyandu schedule entries.
class CachedPosyanduSchedules extends Table {
  @override
  String get tableName => 'posyandu_schedules';

  TextColumn get id => text()();
  TextColumn get facilityId => text().nullable()();
  TextColumn get scheduledDate => text().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached child records (both synced and provisional offline records).
@TableIndex(name: 'idx_children_client_id', columns: {#clientId})
@TableIndex(name: 'idx_children_medical_record_id', columns: {#medicalRecordId})
class CachedChildren extends Table {
  @override
  String get tableName => 'children';

  TextColumn get localId => text()();
  TextColumn get serverId => text().nullable().unique()();
  TextColumn get clientId => text().nullable()();
  TextColumn get medicalRecordId => text().nullable()();
  TextColumn get nik => text().nullable()();
  TextColumn get fullName => text()();
  TextColumn get wilayahId => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get isProvisional =>
      boolean().withDefault(const Constant(false))();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Cached visit records (both synced and provisional offline records).
@TableIndex(name: 'idx_visits_child_server_id', columns: {#childServerId})
@TableIndex(name: 'idx_visits_child_client_id', columns: {#childClientId})
@TableIndex(name: 'idx_visits_client_id', columns: {#clientId})
class CachedVisits extends Table {
  @override
  String get tableName => 'visits';

  TextColumn get localId => text()();
  TextColumn get serverId => text().nullable().unique()();
  TextColumn get clientId => text().nullable()();
  TextColumn get childServerId => text().nullable()();
  TextColumn get childClientId => text().nullable()();
  TextColumn get childMedicalRecordId => text().nullable()();
  TextColumn get facilityId => text().nullable()();
  TextColumn get visitDate => text().nullable()();
  TextColumn get status => text().nullable()();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get rawJson => text()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Timestamped read cache for server-computed views (Immunization Status, Overdue List).
class ReadCache extends Table {
  @override
  String get tableName => 'read_cache';

  TextColumn get cacheKey => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {cacheKey};
}
