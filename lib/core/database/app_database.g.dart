// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SyncStatesTable extends SyncStates
    with TableInfo<$SyncStatesTable, SyncState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _cursorMeta = const VerificationMeta('cursor');
  @override
  late final GeneratedColumn<String> cursor = GeneratedColumn<String>(
    'cursor',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSyncedAtMeta = const VerificationMeta(
    'lastSyncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSyncedAt = GeneratedColumn<DateTime>(
    'last_synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _resetPendingMeta = const VerificationMeta(
    'resetPending',
  );
  @override
  late final GeneratedColumn<bool> resetPending = GeneratedColumn<bool>(
    'reset_pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reset_pending" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    userId,
    cursor,
    lastSyncedAt,
    resetPending,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncState> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('cursor')) {
      context.handle(
        _cursorMeta,
        cursor.isAcceptableOrUnknown(data['cursor']!, _cursorMeta),
      );
    }
    if (data.containsKey('last_synced_at')) {
      context.handle(
        _lastSyncedAtMeta,
        lastSyncedAt.isAcceptableOrUnknown(
          data['last_synced_at']!,
          _lastSyncedAtMeta,
        ),
      );
    }
    if (data.containsKey('reset_pending')) {
      context.handle(
        _resetPendingMeta,
        resetPending.isAcceptableOrUnknown(
          data['reset_pending']!,
          _resetPendingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SyncState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncState(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      cursor: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cursor'],
      ),
      lastSyncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_synced_at'],
      ),
      resetPending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reset_pending'],
      )!,
    );
  }

  @override
  $SyncStatesTable createAlias(String alias) {
    return $SyncStatesTable(attachedDatabase, alias);
  }
}

class SyncState extends DataClass implements Insertable<SyncState> {
  final int id;
  final String userId;
  final String? cursor;
  final DateTime? lastSyncedAt;
  final bool resetPending;
  const SyncState({
    required this.id,
    required this.userId,
    this.cursor,
    this.lastSyncedAt,
    required this.resetPending,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['user_id'] = Variable<String>(userId);
    if (!nullToAbsent || cursor != null) {
      map['cursor'] = Variable<String>(cursor);
    }
    if (!nullToAbsent || lastSyncedAt != null) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt);
    }
    map['reset_pending'] = Variable<bool>(resetPending);
    return map;
  }

  SyncStatesCompanion toCompanion(bool nullToAbsent) {
    return SyncStatesCompanion(
      id: Value(id),
      userId: Value(userId),
      cursor: cursor == null && nullToAbsent
          ? const Value.absent()
          : Value(cursor),
      lastSyncedAt: lastSyncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSyncedAt),
      resetPending: Value(resetPending),
    );
  }

  factory SyncState.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncState(
      id: serializer.fromJson<int>(json['id']),
      userId: serializer.fromJson<String>(json['userId']),
      cursor: serializer.fromJson<String?>(json['cursor']),
      lastSyncedAt: serializer.fromJson<DateTime?>(json['lastSyncedAt']),
      resetPending: serializer.fromJson<bool>(json['resetPending']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'userId': serializer.toJson<String>(userId),
      'cursor': serializer.toJson<String?>(cursor),
      'lastSyncedAt': serializer.toJson<DateTime?>(lastSyncedAt),
      'resetPending': serializer.toJson<bool>(resetPending),
    };
  }

  SyncState copyWith({
    int? id,
    String? userId,
    Value<String?> cursor = const Value.absent(),
    Value<DateTime?> lastSyncedAt = const Value.absent(),
    bool? resetPending,
  }) => SyncState(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    cursor: cursor.present ? cursor.value : this.cursor,
    lastSyncedAt: lastSyncedAt.present ? lastSyncedAt.value : this.lastSyncedAt,
    resetPending: resetPending ?? this.resetPending,
  );
  SyncState copyWithCompanion(SyncStatesCompanion data) {
    return SyncState(
      id: data.id.present ? data.id.value : this.id,
      userId: data.userId.present ? data.userId.value : this.userId,
      cursor: data.cursor.present ? data.cursor.value : this.cursor,
      lastSyncedAt: data.lastSyncedAt.present
          ? data.lastSyncedAt.value
          : this.lastSyncedAt,
      resetPending: data.resetPending.present
          ? data.resetPending.value
          : this.resetPending,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncState(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('cursor: $cursor, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('resetPending: $resetPending')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, userId, cursor, lastSyncedAt, resetPending);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncState &&
          other.id == this.id &&
          other.userId == this.userId &&
          other.cursor == this.cursor &&
          other.lastSyncedAt == this.lastSyncedAt &&
          other.resetPending == this.resetPending);
}

class SyncStatesCompanion extends UpdateCompanion<SyncState> {
  final Value<int> id;
  final Value<String> userId;
  final Value<String?> cursor;
  final Value<DateTime?> lastSyncedAt;
  final Value<bool> resetPending;
  const SyncStatesCompanion({
    this.id = const Value.absent(),
    this.userId = const Value.absent(),
    this.cursor = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.resetPending = const Value.absent(),
  });
  SyncStatesCompanion.insert({
    this.id = const Value.absent(),
    required String userId,
    this.cursor = const Value.absent(),
    this.lastSyncedAt = const Value.absent(),
    this.resetPending = const Value.absent(),
  }) : userId = Value(userId);
  static Insertable<SyncState> custom({
    Expression<int>? id,
    Expression<String>? userId,
    Expression<String>? cursor,
    Expression<DateTime>? lastSyncedAt,
    Expression<bool>? resetPending,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (userId != null) 'user_id': userId,
      if (cursor != null) 'cursor': cursor,
      if (lastSyncedAt != null) 'last_synced_at': lastSyncedAt,
      if (resetPending != null) 'reset_pending': resetPending,
    });
  }

  SyncStatesCompanion copyWith({
    Value<int>? id,
    Value<String>? userId,
    Value<String?>? cursor,
    Value<DateTime?>? lastSyncedAt,
    Value<bool>? resetPending,
  }) {
    return SyncStatesCompanion(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      cursor: cursor ?? this.cursor,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      resetPending: resetPending ?? this.resetPending,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (cursor.present) {
      map['cursor'] = Variable<String>(cursor.value);
    }
    if (lastSyncedAt.present) {
      map['last_synced_at'] = Variable<DateTime>(lastSyncedAt.value);
    }
    if (resetPending.present) {
      map['reset_pending'] = Variable<bool>(resetPending.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStatesCompanion(')
          ..write('id: $id, ')
          ..write('userId: $userId, ')
          ..write('cursor: $cursor, ')
          ..write('lastSyncedAt: $lastSyncedAt, ')
          ..write('resetPending: $resetPending')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, SyncOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _seqMeta = const VerificationMeta('seq');
  @override
  late final GeneratedColumn<int> seq = GeneratedColumn<int>(
    'seq',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _operationIdMeta = const VerificationMeta(
    'operationId',
  );
  @override
  late final GeneratedColumn<String> operationId = GeneratedColumn<String>(
    'operation_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _userIdMeta = const VerificationMeta('userId');
  @override
  late final GeneratedColumn<String> userId = GeneratedColumn<String>(
    'user_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _targetClientIdMeta = const VerificationMeta(
    'targetClientId',
  );
  @override
  late final GeneratedColumn<String> targetClientId = GeneratedColumn<String>(
    'target_client_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetServerIdMeta = const VerificationMeta(
    'targetServerId',
  );
  @override
  late final GeneratedColumn<String> targetServerId = GeneratedColumn<String>(
    'target_server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseVersionMeta = const VerificationMeta(
    'baseVersion',
  );
  @override
  late final GeneratedColumn<int> baseVersion = GeneratedColumn<int>(
    'base_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _errorCodeMeta = const VerificationMeta(
    'errorCode',
  );
  @override
  late final GeneratedColumn<String> errorCode = GeneratedColumn<String>(
    'error_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _errorMessageMeta = const VerificationMeta(
    'errorMessage',
  );
  @override
  late final GeneratedColumn<String> errorMessage = GeneratedColumn<String>(
    'error_message',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverRecordJsonMeta = const VerificationMeta(
    'serverRecordJson',
  );
  @override
  late final GeneratedColumn<String> serverRecordJson = GeneratedColumn<String>(
    'server_record_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _existingImmunizationsJsonMeta =
      const VerificationMeta('existingImmunizationsJson');
  @override
  late final GeneratedColumn<String> existingImmunizationsJson =
      GeneratedColumn<String>(
        'existing_immunizations_json',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _retryCountMeta = const VerificationMeta(
    'retryCount',
  );
  @override
  late final GeneratedColumn<int> retryCount = GeneratedColumn<int>(
    'retry_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    seq,
    operationId,
    userId,
    type,
    targetClientId,
    targetServerId,
    baseVersion,
    payloadJson,
    status,
    errorCode,
    errorMessage,
    serverRecordJson,
    existingImmunizationsJson,
    retryCount,
    nextRetryAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('seq')) {
      context.handle(
        _seqMeta,
        seq.isAcceptableOrUnknown(data['seq']!, _seqMeta),
      );
    }
    if (data.containsKey('operation_id')) {
      context.handle(
        _operationIdMeta,
        operationId.isAcceptableOrUnknown(
          data['operation_id']!,
          _operationIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_operationIdMeta);
    }
    if (data.containsKey('user_id')) {
      context.handle(
        _userIdMeta,
        userId.isAcceptableOrUnknown(data['user_id']!, _userIdMeta),
      );
    } else if (isInserting) {
      context.missing(_userIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('target_client_id')) {
      context.handle(
        _targetClientIdMeta,
        targetClientId.isAcceptableOrUnknown(
          data['target_client_id']!,
          _targetClientIdMeta,
        ),
      );
    }
    if (data.containsKey('target_server_id')) {
      context.handle(
        _targetServerIdMeta,
        targetServerId.isAcceptableOrUnknown(
          data['target_server_id']!,
          _targetServerIdMeta,
        ),
      );
    }
    if (data.containsKey('base_version')) {
      context.handle(
        _baseVersionMeta,
        baseVersion.isAcceptableOrUnknown(
          data['base_version']!,
          _baseVersionMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('error_code')) {
      context.handle(
        _errorCodeMeta,
        errorCode.isAcceptableOrUnknown(data['error_code']!, _errorCodeMeta),
      );
    }
    if (data.containsKey('error_message')) {
      context.handle(
        _errorMessageMeta,
        errorMessage.isAcceptableOrUnknown(
          data['error_message']!,
          _errorMessageMeta,
        ),
      );
    }
    if (data.containsKey('server_record_json')) {
      context.handle(
        _serverRecordJsonMeta,
        serverRecordJson.isAcceptableOrUnknown(
          data['server_record_json']!,
          _serverRecordJsonMeta,
        ),
      );
    }
    if (data.containsKey('existing_immunizations_json')) {
      context.handle(
        _existingImmunizationsJsonMeta,
        existingImmunizationsJson.isAcceptableOrUnknown(
          data['existing_immunizations_json']!,
          _existingImmunizationsJsonMeta,
        ),
      );
    }
    if (data.containsKey('retry_count')) {
      context.handle(
        _retryCountMeta,
        retryCount.isAcceptableOrUnknown(data['retry_count']!, _retryCountMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {seq};
  @override
  SyncOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxData(
      seq: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seq'],
      )!,
      operationId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}operation_id'],
      )!,
      userId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}user_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      targetClientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_client_id'],
      ),
      targetServerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_server_id'],
      ),
      baseVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_version'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      errorCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_code'],
      ),
      errorMessage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_message'],
      ),
      serverRecordJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_record_json'],
      ),
      existingImmunizationsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}existing_immunizations_json'],
      ),
      retryCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retry_count'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class SyncOutboxData extends DataClass implements Insertable<SyncOutboxData> {
  final int seq;
  final String operationId;
  final String userId;
  final String type;
  final String? targetClientId;
  final String? targetServerId;
  final int? baseVersion;
  final String payloadJson;
  final String status;
  final String? errorCode;
  final String? errorMessage;
  final String? serverRecordJson;
  final String? existingImmunizationsJson;
  final int retryCount;
  final DateTime? nextRetryAt;
  final DateTime createdAt;
  const SyncOutboxData({
    required this.seq,
    required this.operationId,
    required this.userId,
    required this.type,
    this.targetClientId,
    this.targetServerId,
    this.baseVersion,
    required this.payloadJson,
    required this.status,
    this.errorCode,
    this.errorMessage,
    this.serverRecordJson,
    this.existingImmunizationsJson,
    required this.retryCount,
    this.nextRetryAt,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['seq'] = Variable<int>(seq);
    map['operation_id'] = Variable<String>(operationId);
    map['user_id'] = Variable<String>(userId);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || targetClientId != null) {
      map['target_client_id'] = Variable<String>(targetClientId);
    }
    if (!nullToAbsent || targetServerId != null) {
      map['target_server_id'] = Variable<String>(targetServerId);
    }
    if (!nullToAbsent || baseVersion != null) {
      map['base_version'] = Variable<int>(baseVersion);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || errorCode != null) {
      map['error_code'] = Variable<String>(errorCode);
    }
    if (!nullToAbsent || errorMessage != null) {
      map['error_message'] = Variable<String>(errorMessage);
    }
    if (!nullToAbsent || serverRecordJson != null) {
      map['server_record_json'] = Variable<String>(serverRecordJson);
    }
    if (!nullToAbsent || existingImmunizationsJson != null) {
      map['existing_immunizations_json'] = Variable<String>(
        existingImmunizationsJson,
      );
    }
    map['retry_count'] = Variable<int>(retryCount);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      seq: Value(seq),
      operationId: Value(operationId),
      userId: Value(userId),
      type: Value(type),
      targetClientId: targetClientId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetClientId),
      targetServerId: targetServerId == null && nullToAbsent
          ? const Value.absent()
          : Value(targetServerId),
      baseVersion: baseVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(baseVersion),
      payloadJson: Value(payloadJson),
      status: Value(status),
      errorCode: errorCode == null && nullToAbsent
          ? const Value.absent()
          : Value(errorCode),
      errorMessage: errorMessage == null && nullToAbsent
          ? const Value.absent()
          : Value(errorMessage),
      serverRecordJson: serverRecordJson == null && nullToAbsent
          ? const Value.absent()
          : Value(serverRecordJson),
      existingImmunizationsJson:
          existingImmunizationsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(existingImmunizationsJson),
      retryCount: Value(retryCount),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      createdAt: Value(createdAt),
    );
  }

  factory SyncOutboxData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxData(
      seq: serializer.fromJson<int>(json['seq']),
      operationId: serializer.fromJson<String>(json['operationId']),
      userId: serializer.fromJson<String>(json['userId']),
      type: serializer.fromJson<String>(json['type']),
      targetClientId: serializer.fromJson<String?>(json['targetClientId']),
      targetServerId: serializer.fromJson<String?>(json['targetServerId']),
      baseVersion: serializer.fromJson<int?>(json['baseVersion']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      status: serializer.fromJson<String>(json['status']),
      errorCode: serializer.fromJson<String?>(json['errorCode']),
      errorMessage: serializer.fromJson<String?>(json['errorMessage']),
      serverRecordJson: serializer.fromJson<String?>(json['serverRecordJson']),
      existingImmunizationsJson: serializer.fromJson<String?>(
        json['existingImmunizationsJson'],
      ),
      retryCount: serializer.fromJson<int>(json['retryCount']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'seq': serializer.toJson<int>(seq),
      'operationId': serializer.toJson<String>(operationId),
      'userId': serializer.toJson<String>(userId),
      'type': serializer.toJson<String>(type),
      'targetClientId': serializer.toJson<String?>(targetClientId),
      'targetServerId': serializer.toJson<String?>(targetServerId),
      'baseVersion': serializer.toJson<int?>(baseVersion),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'status': serializer.toJson<String>(status),
      'errorCode': serializer.toJson<String?>(errorCode),
      'errorMessage': serializer.toJson<String?>(errorMessage),
      'serverRecordJson': serializer.toJson<String?>(serverRecordJson),
      'existingImmunizationsJson': serializer.toJson<String?>(
        existingImmunizationsJson,
      ),
      'retryCount': serializer.toJson<int>(retryCount),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SyncOutboxData copyWith({
    int? seq,
    String? operationId,
    String? userId,
    String? type,
    Value<String?> targetClientId = const Value.absent(),
    Value<String?> targetServerId = const Value.absent(),
    Value<int?> baseVersion = const Value.absent(),
    String? payloadJson,
    String? status,
    Value<String?> errorCode = const Value.absent(),
    Value<String?> errorMessage = const Value.absent(),
    Value<String?> serverRecordJson = const Value.absent(),
    Value<String?> existingImmunizationsJson = const Value.absent(),
    int? retryCount,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    DateTime? createdAt,
  }) => SyncOutboxData(
    seq: seq ?? this.seq,
    operationId: operationId ?? this.operationId,
    userId: userId ?? this.userId,
    type: type ?? this.type,
    targetClientId: targetClientId.present
        ? targetClientId.value
        : this.targetClientId,
    targetServerId: targetServerId.present
        ? targetServerId.value
        : this.targetServerId,
    baseVersion: baseVersion.present ? baseVersion.value : this.baseVersion,
    payloadJson: payloadJson ?? this.payloadJson,
    status: status ?? this.status,
    errorCode: errorCode.present ? errorCode.value : this.errorCode,
    errorMessage: errorMessage.present ? errorMessage.value : this.errorMessage,
    serverRecordJson: serverRecordJson.present
        ? serverRecordJson.value
        : this.serverRecordJson,
    existingImmunizationsJson: existingImmunizationsJson.present
        ? existingImmunizationsJson.value
        : this.existingImmunizationsJson,
    retryCount: retryCount ?? this.retryCount,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    createdAt: createdAt ?? this.createdAt,
  );
  SyncOutboxData copyWithCompanion(SyncOutboxCompanion data) {
    return SyncOutboxData(
      seq: data.seq.present ? data.seq.value : this.seq,
      operationId: data.operationId.present
          ? data.operationId.value
          : this.operationId,
      userId: data.userId.present ? data.userId.value : this.userId,
      type: data.type.present ? data.type.value : this.type,
      targetClientId: data.targetClientId.present
          ? data.targetClientId.value
          : this.targetClientId,
      targetServerId: data.targetServerId.present
          ? data.targetServerId.value
          : this.targetServerId,
      baseVersion: data.baseVersion.present
          ? data.baseVersion.value
          : this.baseVersion,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      status: data.status.present ? data.status.value : this.status,
      errorCode: data.errorCode.present ? data.errorCode.value : this.errorCode,
      errorMessage: data.errorMessage.present
          ? data.errorMessage.value
          : this.errorMessage,
      serverRecordJson: data.serverRecordJson.present
          ? data.serverRecordJson.value
          : this.serverRecordJson,
      existingImmunizationsJson: data.existingImmunizationsJson.present
          ? data.existingImmunizationsJson.value
          : this.existingImmunizationsJson,
      retryCount: data.retryCount.present
          ? data.retryCount.value
          : this.retryCount,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxData(')
          ..write('seq: $seq, ')
          ..write('operationId: $operationId, ')
          ..write('userId: $userId, ')
          ..write('type: $type, ')
          ..write('targetClientId: $targetClientId, ')
          ..write('targetServerId: $targetServerId, ')
          ..write('baseVersion: $baseVersion, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('errorCode: $errorCode, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('serverRecordJson: $serverRecordJson, ')
          ..write('existingImmunizationsJson: $existingImmunizationsJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    seq,
    operationId,
    userId,
    type,
    targetClientId,
    targetServerId,
    baseVersion,
    payloadJson,
    status,
    errorCode,
    errorMessage,
    serverRecordJson,
    existingImmunizationsJson,
    retryCount,
    nextRetryAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxData &&
          other.seq == this.seq &&
          other.operationId == this.operationId &&
          other.userId == this.userId &&
          other.type == this.type &&
          other.targetClientId == this.targetClientId &&
          other.targetServerId == this.targetServerId &&
          other.baseVersion == this.baseVersion &&
          other.payloadJson == this.payloadJson &&
          other.status == this.status &&
          other.errorCode == this.errorCode &&
          other.errorMessage == this.errorMessage &&
          other.serverRecordJson == this.serverRecordJson &&
          other.existingImmunizationsJson == this.existingImmunizationsJson &&
          other.retryCount == this.retryCount &&
          other.nextRetryAt == this.nextRetryAt &&
          other.createdAt == this.createdAt);
}

class SyncOutboxCompanion extends UpdateCompanion<SyncOutboxData> {
  final Value<int> seq;
  final Value<String> operationId;
  final Value<String> userId;
  final Value<String> type;
  final Value<String?> targetClientId;
  final Value<String?> targetServerId;
  final Value<int?> baseVersion;
  final Value<String> payloadJson;
  final Value<String> status;
  final Value<String?> errorCode;
  final Value<String?> errorMessage;
  final Value<String?> serverRecordJson;
  final Value<String?> existingImmunizationsJson;
  final Value<int> retryCount;
  final Value<DateTime?> nextRetryAt;
  final Value<DateTime> createdAt;
  const SyncOutboxCompanion({
    this.seq = const Value.absent(),
    this.operationId = const Value.absent(),
    this.userId = const Value.absent(),
    this.type = const Value.absent(),
    this.targetClientId = const Value.absent(),
    this.targetServerId = const Value.absent(),
    this.baseVersion = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.status = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.serverRecordJson = const Value.absent(),
    this.existingImmunizationsJson = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    this.seq = const Value.absent(),
    required String operationId,
    required String userId,
    required String type,
    this.targetClientId = const Value.absent(),
    this.targetServerId = const Value.absent(),
    this.baseVersion = const Value.absent(),
    required String payloadJson,
    this.status = const Value.absent(),
    this.errorCode = const Value.absent(),
    this.errorMessage = const Value.absent(),
    this.serverRecordJson = const Value.absent(),
    this.existingImmunizationsJson = const Value.absent(),
    this.retryCount = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  }) : operationId = Value(operationId),
       userId = Value(userId),
       type = Value(type),
       payloadJson = Value(payloadJson);
  static Insertable<SyncOutboxData> custom({
    Expression<int>? seq,
    Expression<String>? operationId,
    Expression<String>? userId,
    Expression<String>? type,
    Expression<String>? targetClientId,
    Expression<String>? targetServerId,
    Expression<int>? baseVersion,
    Expression<String>? payloadJson,
    Expression<String>? status,
    Expression<String>? errorCode,
    Expression<String>? errorMessage,
    Expression<String>? serverRecordJson,
    Expression<String>? existingImmunizationsJson,
    Expression<int>? retryCount,
    Expression<DateTime>? nextRetryAt,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (seq != null) 'seq': seq,
      if (operationId != null) 'operation_id': operationId,
      if (userId != null) 'user_id': userId,
      if (type != null) 'type': type,
      if (targetClientId != null) 'target_client_id': targetClientId,
      if (targetServerId != null) 'target_server_id': targetServerId,
      if (baseVersion != null) 'base_version': baseVersion,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (status != null) 'status': status,
      if (errorCode != null) 'error_code': errorCode,
      if (errorMessage != null) 'error_message': errorMessage,
      if (serverRecordJson != null) 'server_record_json': serverRecordJson,
      if (existingImmunizationsJson != null)
        'existing_immunizations_json': existingImmunizationsJson,
      if (retryCount != null) 'retry_count': retryCount,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SyncOutboxCompanion copyWith({
    Value<int>? seq,
    Value<String>? operationId,
    Value<String>? userId,
    Value<String>? type,
    Value<String?>? targetClientId,
    Value<String?>? targetServerId,
    Value<int?>? baseVersion,
    Value<String>? payloadJson,
    Value<String>? status,
    Value<String?>? errorCode,
    Value<String?>? errorMessage,
    Value<String?>? serverRecordJson,
    Value<String?>? existingImmunizationsJson,
    Value<int>? retryCount,
    Value<DateTime?>? nextRetryAt,
    Value<DateTime>? createdAt,
  }) {
    return SyncOutboxCompanion(
      seq: seq ?? this.seq,
      operationId: operationId ?? this.operationId,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      targetClientId: targetClientId ?? this.targetClientId,
      targetServerId: targetServerId ?? this.targetServerId,
      baseVersion: baseVersion ?? this.baseVersion,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      errorCode: errorCode ?? this.errorCode,
      errorMessage: errorMessage ?? this.errorMessage,
      serverRecordJson: serverRecordJson ?? this.serverRecordJson,
      existingImmunizationsJson:
          existingImmunizationsJson ?? this.existingImmunizationsJson,
      retryCount: retryCount ?? this.retryCount,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (seq.present) {
      map['seq'] = Variable<int>(seq.value);
    }
    if (operationId.present) {
      map['operation_id'] = Variable<String>(operationId.value);
    }
    if (userId.present) {
      map['user_id'] = Variable<String>(userId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (targetClientId.present) {
      map['target_client_id'] = Variable<String>(targetClientId.value);
    }
    if (targetServerId.present) {
      map['target_server_id'] = Variable<String>(targetServerId.value);
    }
    if (baseVersion.present) {
      map['base_version'] = Variable<int>(baseVersion.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (errorCode.present) {
      map['error_code'] = Variable<String>(errorCode.value);
    }
    if (errorMessage.present) {
      map['error_message'] = Variable<String>(errorMessage.value);
    }
    if (serverRecordJson.present) {
      map['server_record_json'] = Variable<String>(serverRecordJson.value);
    }
    if (existingImmunizationsJson.present) {
      map['existing_immunizations_json'] = Variable<String>(
        existingImmunizationsJson.value,
      );
    }
    if (retryCount.present) {
      map['retry_count'] = Variable<int>(retryCount.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('seq: $seq, ')
          ..write('operationId: $operationId, ')
          ..write('userId: $userId, ')
          ..write('type: $type, ')
          ..write('targetClientId: $targetClientId, ')
          ..write('targetServerId: $targetServerId, ')
          ..write('baseVersion: $baseVersion, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('errorCode: $errorCode, ')
          ..write('errorMessage: $errorMessage, ')
          ..write('serverRecordJson: $serverRecordJson, ')
          ..write('existingImmunizationsJson: $existingImmunizationsJson, ')
          ..write('retryCount: $retryCount, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CachedVaccinesTable extends CachedVaccines
    with TableInfo<$CachedVaccinesTable, CachedVaccine> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedVaccinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, rawJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vaccines';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedVaccine> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedVaccine map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedVaccine(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedVaccinesTable createAlias(String alias) {
    return $CachedVaccinesTable(attachedDatabase, alias);
  }
}

class CachedVaccine extends DataClass implements Insertable<CachedVaccine> {
  final String id;
  final String name;
  final String rawJson;
  const CachedVaccine({
    required this.id,
    required this.name,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedVaccinesCompanion toCompanion(bool nullToAbsent) {
    return CachedVaccinesCompanion(
      id: Value(id),
      name: Value(name),
      rawJson: Value(rawJson),
    );
  }

  factory CachedVaccine.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedVaccine(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedVaccine copyWith({String? id, String? name, String? rawJson}) =>
      CachedVaccine(
        id: id ?? this.id,
        name: name ?? this.name,
        rawJson: rawJson ?? this.rawJson,
      );
  CachedVaccine copyWithCompanion(CachedVaccinesCompanion data) {
    return CachedVaccine(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedVaccine(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, rawJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedVaccine &&
          other.id == this.id &&
          other.name == this.name &&
          other.rawJson == this.rawJson);
}

class CachedVaccinesCompanion extends UpdateCompanion<CachedVaccine> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedVaccinesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedVaccinesCompanion.insert({
    required String id,
    required String name,
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       rawJson = Value(rawJson);
  static Insertable<CachedVaccine> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedVaccinesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedVaccinesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedVaccinesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedReactionTypesTable extends CachedReactionTypes
    with TableInfo<$CachedReactionTypesTable, CachedReactionType> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedReactionTypesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, rawJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reaction_types';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedReactionType> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedReactionType map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedReactionType(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedReactionTypesTable createAlias(String alias) {
    return $CachedReactionTypesTable(attachedDatabase, alias);
  }
}

class CachedReactionType extends DataClass
    implements Insertable<CachedReactionType> {
  final String id;
  final String name;
  final String rawJson;
  const CachedReactionType({
    required this.id,
    required this.name,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedReactionTypesCompanion toCompanion(bool nullToAbsent) {
    return CachedReactionTypesCompanion(
      id: Value(id),
      name: Value(name),
      rawJson: Value(rawJson),
    );
  }

  factory CachedReactionType.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedReactionType(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedReactionType copyWith({String? id, String? name, String? rawJson}) =>
      CachedReactionType(
        id: id ?? this.id,
        name: name ?? this.name,
        rawJson: rawJson ?? this.rawJson,
      );
  CachedReactionType copyWithCompanion(CachedReactionTypesCompanion data) {
    return CachedReactionType(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedReactionType(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, rawJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedReactionType &&
          other.id == this.id &&
          other.name == this.name &&
          other.rawJson == this.rawJson);
}

class CachedReactionTypesCompanion extends UpdateCompanion<CachedReactionType> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedReactionTypesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedReactionTypesCompanion.insert({
    required String id,
    required String name,
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       rawJson = Value(rawJson);
  static Insertable<CachedReactionType> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedReactionTypesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedReactionTypesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedReactionTypesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedWilayahTable extends CachedWilayah
    with TableInfo<$CachedWilayahTable, CachedWilayahData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedWilayahTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _parentIdMeta = const VerificationMeta(
    'parentId',
  );
  @override
  late final GeneratedColumn<String> parentId = GeneratedColumn<String>(
    'parent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _levelMeta = const VerificationMeta('level');
  @override
  late final GeneratedColumn<String> level = GeneratedColumn<String>(
    'level',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, parentId, level, name, rawJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'wilayah';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedWilayahData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('parent_id')) {
      context.handle(
        _parentIdMeta,
        parentId.isAcceptableOrUnknown(data['parent_id']!, _parentIdMeta),
      );
    }
    if (data.containsKey('level')) {
      context.handle(
        _levelMeta,
        level.isAcceptableOrUnknown(data['level']!, _levelMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedWilayahData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedWilayahData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      parentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_id'],
      ),
      level: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}level'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedWilayahTable createAlias(String alias) {
    return $CachedWilayahTable(attachedDatabase, alias);
  }
}

class CachedWilayahData extends DataClass
    implements Insertable<CachedWilayahData> {
  final String id;
  final String? parentId;
  final String? level;
  final String name;
  final String rawJson;
  const CachedWilayahData({
    required this.id,
    this.parentId,
    this.level,
    required this.name,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || parentId != null) {
      map['parent_id'] = Variable<String>(parentId);
    }
    if (!nullToAbsent || level != null) {
      map['level'] = Variable<String>(level);
    }
    map['name'] = Variable<String>(name);
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedWilayahCompanion toCompanion(bool nullToAbsent) {
    return CachedWilayahCompanion(
      id: Value(id),
      parentId: parentId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentId),
      level: level == null && nullToAbsent
          ? const Value.absent()
          : Value(level),
      name: Value(name),
      rawJson: Value(rawJson),
    );
  }

  factory CachedWilayahData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedWilayahData(
      id: serializer.fromJson<String>(json['id']),
      parentId: serializer.fromJson<String?>(json['parentId']),
      level: serializer.fromJson<String?>(json['level']),
      name: serializer.fromJson<String>(json['name']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'parentId': serializer.toJson<String?>(parentId),
      'level': serializer.toJson<String?>(level),
      'name': serializer.toJson<String>(name),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedWilayahData copyWith({
    String? id,
    Value<String?> parentId = const Value.absent(),
    Value<String?> level = const Value.absent(),
    String? name,
    String? rawJson,
  }) => CachedWilayahData(
    id: id ?? this.id,
    parentId: parentId.present ? parentId.value : this.parentId,
    level: level.present ? level.value : this.level,
    name: name ?? this.name,
    rawJson: rawJson ?? this.rawJson,
  );
  CachedWilayahData copyWithCompanion(CachedWilayahCompanion data) {
    return CachedWilayahData(
      id: data.id.present ? data.id.value : this.id,
      parentId: data.parentId.present ? data.parentId.value : this.parentId,
      level: data.level.present ? data.level.value : this.level,
      name: data.name.present ? data.name.value : this.name,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedWilayahData(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('level: $level, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, parentId, level, name, rawJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedWilayahData &&
          other.id == this.id &&
          other.parentId == this.parentId &&
          other.level == this.level &&
          other.name == this.name &&
          other.rawJson == this.rawJson);
}

class CachedWilayahCompanion extends UpdateCompanion<CachedWilayahData> {
  final Value<String> id;
  final Value<String?> parentId;
  final Value<String?> level;
  final Value<String> name;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedWilayahCompanion({
    this.id = const Value.absent(),
    this.parentId = const Value.absent(),
    this.level = const Value.absent(),
    this.name = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedWilayahCompanion.insert({
    required String id,
    this.parentId = const Value.absent(),
    this.level = const Value.absent(),
    required String name,
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       rawJson = Value(rawJson);
  static Insertable<CachedWilayahData> custom({
    Expression<String>? id,
    Expression<String>? parentId,
    Expression<String>? level,
    Expression<String>? name,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (parentId != null) 'parent_id': parentId,
      if (level != null) 'level': level,
      if (name != null) 'name': name,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedWilayahCompanion copyWith({
    Value<String>? id,
    Value<String?>? parentId,
    Value<String?>? level,
    Value<String>? name,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedWilayahCompanion(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      level: level ?? this.level,
      name: name ?? this.name,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (parentId.present) {
      map['parent_id'] = Variable<String>(parentId.value);
    }
    if (level.present) {
      map['level'] = Variable<String>(level.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedWilayahCompanion(')
          ..write('id: $id, ')
          ..write('parentId: $parentId, ')
          ..write('level: $level, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFacilitiesTable extends CachedFacilities
    with TableInfo<$CachedFacilitiesTable, CachedFacility> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFacilitiesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, rawJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'facilities';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFacility> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedFacility map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFacility(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedFacilitiesTable createAlias(String alias) {
    return $CachedFacilitiesTable(attachedDatabase, alias);
  }
}

class CachedFacility extends DataClass implements Insertable<CachedFacility> {
  final String id;
  final String name;
  final String rawJson;
  const CachedFacility({
    required this.id,
    required this.name,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedFacilitiesCompanion toCompanion(bool nullToAbsent) {
    return CachedFacilitiesCompanion(
      id: Value(id),
      name: Value(name),
      rawJson: Value(rawJson),
    );
  }

  factory CachedFacility.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFacility(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedFacility copyWith({String? id, String? name, String? rawJson}) =>
      CachedFacility(
        id: id ?? this.id,
        name: name ?? this.name,
        rawJson: rawJson ?? this.rawJson,
      );
  CachedFacility copyWithCompanion(CachedFacilitiesCompanion data) {
    return CachedFacility(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFacility(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, rawJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFacility &&
          other.id == this.id &&
          other.name == this.name &&
          other.rawJson == this.rawJson);
}

class CachedFacilitiesCompanion extends UpdateCompanion<CachedFacility> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedFacilitiesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFacilitiesCompanion.insert({
    required String id,
    required String name,
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       rawJson = Value(rawJson);
  static Insertable<CachedFacility> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFacilitiesCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedFacilitiesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFacilitiesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedPosyanduSchedulesTable extends CachedPosyanduSchedules
    with TableInfo<$CachedPosyanduSchedulesTable, CachedPosyanduSchedule> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedPosyanduSchedulesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _facilityIdMeta = const VerificationMeta(
    'facilityId',
  );
  @override
  late final GeneratedColumn<String> facilityId = GeneratedColumn<String>(
    'facility_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledDateMeta = const VerificationMeta(
    'scheduledDate',
  );
  @override
  late final GeneratedColumn<String> scheduledDate = GeneratedColumn<String>(
    'scheduled_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    facilityId,
    scheduledDate,
    status,
    rawJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'posyandu_schedules';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedPosyanduSchedule> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('facility_id')) {
      context.handle(
        _facilityIdMeta,
        facilityId.isAcceptableOrUnknown(data['facility_id']!, _facilityIdMeta),
      );
    }
    if (data.containsKey('scheduled_date')) {
      context.handle(
        _scheduledDateMeta,
        scheduledDate.isAcceptableOrUnknown(
          data['scheduled_date']!,
          _scheduledDateMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedPosyanduSchedule map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedPosyanduSchedule(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      facilityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}facility_id'],
      ),
      scheduledDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_date'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedPosyanduSchedulesTable createAlias(String alias) {
    return $CachedPosyanduSchedulesTable(attachedDatabase, alias);
  }
}

class CachedPosyanduSchedule extends DataClass
    implements Insertable<CachedPosyanduSchedule> {
  final String id;
  final String? facilityId;
  final String? scheduledDate;
  final String? status;
  final String rawJson;
  const CachedPosyanduSchedule({
    required this.id,
    this.facilityId,
    this.scheduledDate,
    this.status,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || facilityId != null) {
      map['facility_id'] = Variable<String>(facilityId);
    }
    if (!nullToAbsent || scheduledDate != null) {
      map['scheduled_date'] = Variable<String>(scheduledDate);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedPosyanduSchedulesCompanion toCompanion(bool nullToAbsent) {
    return CachedPosyanduSchedulesCompanion(
      id: Value(id),
      facilityId: facilityId == null && nullToAbsent
          ? const Value.absent()
          : Value(facilityId),
      scheduledDate: scheduledDate == null && nullToAbsent
          ? const Value.absent()
          : Value(scheduledDate),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      rawJson: Value(rawJson),
    );
  }

  factory CachedPosyanduSchedule.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedPosyanduSchedule(
      id: serializer.fromJson<String>(json['id']),
      facilityId: serializer.fromJson<String?>(json['facilityId']),
      scheduledDate: serializer.fromJson<String?>(json['scheduledDate']),
      status: serializer.fromJson<String?>(json['status']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'facilityId': serializer.toJson<String?>(facilityId),
      'scheduledDate': serializer.toJson<String?>(scheduledDate),
      'status': serializer.toJson<String?>(status),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedPosyanduSchedule copyWith({
    String? id,
    Value<String?> facilityId = const Value.absent(),
    Value<String?> scheduledDate = const Value.absent(),
    Value<String?> status = const Value.absent(),
    String? rawJson,
  }) => CachedPosyanduSchedule(
    id: id ?? this.id,
    facilityId: facilityId.present ? facilityId.value : this.facilityId,
    scheduledDate: scheduledDate.present
        ? scheduledDate.value
        : this.scheduledDate,
    status: status.present ? status.value : this.status,
    rawJson: rawJson ?? this.rawJson,
  );
  CachedPosyanduSchedule copyWithCompanion(
    CachedPosyanduSchedulesCompanion data,
  ) {
    return CachedPosyanduSchedule(
      id: data.id.present ? data.id.value : this.id,
      facilityId: data.facilityId.present
          ? data.facilityId.value
          : this.facilityId,
      scheduledDate: data.scheduledDate.present
          ? data.scheduledDate.value
          : this.scheduledDate,
      status: data.status.present ? data.status.value : this.status,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedPosyanduSchedule(')
          ..write('id: $id, ')
          ..write('facilityId: $facilityId, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('status: $status, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, facilityId, scheduledDate, status, rawJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedPosyanduSchedule &&
          other.id == this.id &&
          other.facilityId == this.facilityId &&
          other.scheduledDate == this.scheduledDate &&
          other.status == this.status &&
          other.rawJson == this.rawJson);
}

class CachedPosyanduSchedulesCompanion
    extends UpdateCompanion<CachedPosyanduSchedule> {
  final Value<String> id;
  final Value<String?> facilityId;
  final Value<String?> scheduledDate;
  final Value<String?> status;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedPosyanduSchedulesCompanion({
    this.id = const Value.absent(),
    this.facilityId = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.status = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedPosyanduSchedulesCompanion.insert({
    required String id,
    this.facilityId = const Value.absent(),
    this.scheduledDate = const Value.absent(),
    this.status = const Value.absent(),
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       rawJson = Value(rawJson);
  static Insertable<CachedPosyanduSchedule> custom({
    Expression<String>? id,
    Expression<String>? facilityId,
    Expression<String>? scheduledDate,
    Expression<String>? status,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (facilityId != null) 'facility_id': facilityId,
      if (scheduledDate != null) 'scheduled_date': scheduledDate,
      if (status != null) 'status': status,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedPosyanduSchedulesCompanion copyWith({
    Value<String>? id,
    Value<String?>? facilityId,
    Value<String?>? scheduledDate,
    Value<String?>? status,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedPosyanduSchedulesCompanion(
      id: id ?? this.id,
      facilityId: facilityId ?? this.facilityId,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      status: status ?? this.status,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (facilityId.present) {
      map['facility_id'] = Variable<String>(facilityId.value);
    }
    if (scheduledDate.present) {
      map['scheduled_date'] = Variable<String>(scheduledDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedPosyanduSchedulesCompanion(')
          ..write('id: $id, ')
          ..write('facilityId: $facilityId, ')
          ..write('scheduledDate: $scheduledDate, ')
          ..write('status: $status, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedChildrenTable extends CachedChildren
    with TableInfo<$CachedChildrenTable, CachedChildrenData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedChildrenTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _medicalRecordIdMeta = const VerificationMeta(
    'medicalRecordId',
  );
  @override
  late final GeneratedColumn<String> medicalRecordId = GeneratedColumn<String>(
    'medical_record_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nikMeta = const VerificationMeta('nik');
  @override
  late final GeneratedColumn<String> nik = GeneratedColumn<String>(
    'nik',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fullNameMeta = const VerificationMeta(
    'fullName',
  );
  @override
  late final GeneratedColumn<String> fullName = GeneratedColumn<String>(
    'full_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wilayahIdMeta = const VerificationMeta(
    'wilayahId',
  );
  @override
  late final GeneratedColumn<String> wilayahId = GeneratedColumn<String>(
    'wilayah_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _isProvisionalMeta = const VerificationMeta(
    'isProvisional',
  );
  @override
  late final GeneratedColumn<bool> isProvisional = GeneratedColumn<bool>(
    'is_provisional',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_provisional" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    serverId,
    clientId,
    medicalRecordId,
    nik,
    fullName,
    wilayahId,
    version,
    isProvisional,
    rawJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'children';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedChildrenData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    }
    if (data.containsKey('medical_record_id')) {
      context.handle(
        _medicalRecordIdMeta,
        medicalRecordId.isAcceptableOrUnknown(
          data['medical_record_id']!,
          _medicalRecordIdMeta,
        ),
      );
    }
    if (data.containsKey('nik')) {
      context.handle(
        _nikMeta,
        nik.isAcceptableOrUnknown(data['nik']!, _nikMeta),
      );
    }
    if (data.containsKey('full_name')) {
      context.handle(
        _fullNameMeta,
        fullName.isAcceptableOrUnknown(data['full_name']!, _fullNameMeta),
      );
    } else if (isInserting) {
      context.missing(_fullNameMeta);
    }
    if (data.containsKey('wilayah_id')) {
      context.handle(
        _wilayahIdMeta,
        wilayahId.isAcceptableOrUnknown(data['wilayah_id']!, _wilayahIdMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('is_provisional')) {
      context.handle(
        _isProvisionalMeta,
        isProvisional.isAcceptableOrUnknown(
          data['is_provisional']!,
          _isProvisionalMeta,
        ),
      );
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  CachedChildrenData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedChildrenData(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      ),
      medicalRecordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}medical_record_id'],
      ),
      nik: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}nik'],
      ),
      fullName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}full_name'],
      )!,
      wilayahId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}wilayah_id'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      isProvisional: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_provisional'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedChildrenTable createAlias(String alias) {
    return $CachedChildrenTable(attachedDatabase, alias);
  }
}

class CachedChildrenData extends DataClass
    implements Insertable<CachedChildrenData> {
  final String localId;
  final String? serverId;
  final String? clientId;
  final String? medicalRecordId;
  final String? nik;
  final String fullName;
  final String? wilayahId;
  final int version;
  final bool isProvisional;
  final String rawJson;
  const CachedChildrenData({
    required this.localId,
    this.serverId,
    this.clientId,
    this.medicalRecordId,
    this.nik,
    required this.fullName,
    this.wilayahId,
    required this.version,
    required this.isProvisional,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    if (!nullToAbsent || clientId != null) {
      map['client_id'] = Variable<String>(clientId);
    }
    if (!nullToAbsent || medicalRecordId != null) {
      map['medical_record_id'] = Variable<String>(medicalRecordId);
    }
    if (!nullToAbsent || nik != null) {
      map['nik'] = Variable<String>(nik);
    }
    map['full_name'] = Variable<String>(fullName);
    if (!nullToAbsent || wilayahId != null) {
      map['wilayah_id'] = Variable<String>(wilayahId);
    }
    map['version'] = Variable<int>(version);
    map['is_provisional'] = Variable<bool>(isProvisional);
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedChildrenCompanion toCompanion(bool nullToAbsent) {
    return CachedChildrenCompanion(
      localId: Value(localId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      clientId: clientId == null && nullToAbsent
          ? const Value.absent()
          : Value(clientId),
      medicalRecordId: medicalRecordId == null && nullToAbsent
          ? const Value.absent()
          : Value(medicalRecordId),
      nik: nik == null && nullToAbsent ? const Value.absent() : Value(nik),
      fullName: Value(fullName),
      wilayahId: wilayahId == null && nullToAbsent
          ? const Value.absent()
          : Value(wilayahId),
      version: Value(version),
      isProvisional: Value(isProvisional),
      rawJson: Value(rawJson),
    );
  }

  factory CachedChildrenData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedChildrenData(
      localId: serializer.fromJson<String>(json['localId']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      clientId: serializer.fromJson<String?>(json['clientId']),
      medicalRecordId: serializer.fromJson<String?>(json['medicalRecordId']),
      nik: serializer.fromJson<String?>(json['nik']),
      fullName: serializer.fromJson<String>(json['fullName']),
      wilayahId: serializer.fromJson<String?>(json['wilayahId']),
      version: serializer.fromJson<int>(json['version']),
      isProvisional: serializer.fromJson<bool>(json['isProvisional']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'serverId': serializer.toJson<String?>(serverId),
      'clientId': serializer.toJson<String?>(clientId),
      'medicalRecordId': serializer.toJson<String?>(medicalRecordId),
      'nik': serializer.toJson<String?>(nik),
      'fullName': serializer.toJson<String>(fullName),
      'wilayahId': serializer.toJson<String?>(wilayahId),
      'version': serializer.toJson<int>(version),
      'isProvisional': serializer.toJson<bool>(isProvisional),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedChildrenData copyWith({
    String? localId,
    Value<String?> serverId = const Value.absent(),
    Value<String?> clientId = const Value.absent(),
    Value<String?> medicalRecordId = const Value.absent(),
    Value<String?> nik = const Value.absent(),
    String? fullName,
    Value<String?> wilayahId = const Value.absent(),
    int? version,
    bool? isProvisional,
    String? rawJson,
  }) => CachedChildrenData(
    localId: localId ?? this.localId,
    serverId: serverId.present ? serverId.value : this.serverId,
    clientId: clientId.present ? clientId.value : this.clientId,
    medicalRecordId: medicalRecordId.present
        ? medicalRecordId.value
        : this.medicalRecordId,
    nik: nik.present ? nik.value : this.nik,
    fullName: fullName ?? this.fullName,
    wilayahId: wilayahId.present ? wilayahId.value : this.wilayahId,
    version: version ?? this.version,
    isProvisional: isProvisional ?? this.isProvisional,
    rawJson: rawJson ?? this.rawJson,
  );
  CachedChildrenData copyWithCompanion(CachedChildrenCompanion data) {
    return CachedChildrenData(
      localId: data.localId.present ? data.localId.value : this.localId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      medicalRecordId: data.medicalRecordId.present
          ? data.medicalRecordId.value
          : this.medicalRecordId,
      nik: data.nik.present ? data.nik.value : this.nik,
      fullName: data.fullName.present ? data.fullName.value : this.fullName,
      wilayahId: data.wilayahId.present ? data.wilayahId.value : this.wilayahId,
      version: data.version.present ? data.version.value : this.version,
      isProvisional: data.isProvisional.present
          ? data.isProvisional.value
          : this.isProvisional,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedChildrenData(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('clientId: $clientId, ')
          ..write('medicalRecordId: $medicalRecordId, ')
          ..write('nik: $nik, ')
          ..write('fullName: $fullName, ')
          ..write('wilayahId: $wilayahId, ')
          ..write('version: $version, ')
          ..write('isProvisional: $isProvisional, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    serverId,
    clientId,
    medicalRecordId,
    nik,
    fullName,
    wilayahId,
    version,
    isProvisional,
    rawJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedChildrenData &&
          other.localId == this.localId &&
          other.serverId == this.serverId &&
          other.clientId == this.clientId &&
          other.medicalRecordId == this.medicalRecordId &&
          other.nik == this.nik &&
          other.fullName == this.fullName &&
          other.wilayahId == this.wilayahId &&
          other.version == this.version &&
          other.isProvisional == this.isProvisional &&
          other.rawJson == this.rawJson);
}

class CachedChildrenCompanion extends UpdateCompanion<CachedChildrenData> {
  final Value<String> localId;
  final Value<String?> serverId;
  final Value<String?> clientId;
  final Value<String?> medicalRecordId;
  final Value<String?> nik;
  final Value<String> fullName;
  final Value<String?> wilayahId;
  final Value<int> version;
  final Value<bool> isProvisional;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedChildrenCompanion({
    this.localId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.clientId = const Value.absent(),
    this.medicalRecordId = const Value.absent(),
    this.nik = const Value.absent(),
    this.fullName = const Value.absent(),
    this.wilayahId = const Value.absent(),
    this.version = const Value.absent(),
    this.isProvisional = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedChildrenCompanion.insert({
    required String localId,
    this.serverId = const Value.absent(),
    this.clientId = const Value.absent(),
    this.medicalRecordId = const Value.absent(),
    this.nik = const Value.absent(),
    required String fullName,
    this.wilayahId = const Value.absent(),
    this.version = const Value.absent(),
    this.isProvisional = const Value.absent(),
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       fullName = Value(fullName),
       rawJson = Value(rawJson);
  static Insertable<CachedChildrenData> custom({
    Expression<String>? localId,
    Expression<String>? serverId,
    Expression<String>? clientId,
    Expression<String>? medicalRecordId,
    Expression<String>? nik,
    Expression<String>? fullName,
    Expression<String>? wilayahId,
    Expression<int>? version,
    Expression<bool>? isProvisional,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (serverId != null) 'server_id': serverId,
      if (clientId != null) 'client_id': clientId,
      if (medicalRecordId != null) 'medical_record_id': medicalRecordId,
      if (nik != null) 'nik': nik,
      if (fullName != null) 'full_name': fullName,
      if (wilayahId != null) 'wilayah_id': wilayahId,
      if (version != null) 'version': version,
      if (isProvisional != null) 'is_provisional': isProvisional,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedChildrenCompanion copyWith({
    Value<String>? localId,
    Value<String?>? serverId,
    Value<String?>? clientId,
    Value<String?>? medicalRecordId,
    Value<String?>? nik,
    Value<String>? fullName,
    Value<String?>? wilayahId,
    Value<int>? version,
    Value<bool>? isProvisional,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedChildrenCompanion(
      localId: localId ?? this.localId,
      serverId: serverId ?? this.serverId,
      clientId: clientId ?? this.clientId,
      medicalRecordId: medicalRecordId ?? this.medicalRecordId,
      nik: nik ?? this.nik,
      fullName: fullName ?? this.fullName,
      wilayahId: wilayahId ?? this.wilayahId,
      version: version ?? this.version,
      isProvisional: isProvisional ?? this.isProvisional,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (medicalRecordId.present) {
      map['medical_record_id'] = Variable<String>(medicalRecordId.value);
    }
    if (nik.present) {
      map['nik'] = Variable<String>(nik.value);
    }
    if (fullName.present) {
      map['full_name'] = Variable<String>(fullName.value);
    }
    if (wilayahId.present) {
      map['wilayah_id'] = Variable<String>(wilayahId.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (isProvisional.present) {
      map['is_provisional'] = Variable<bool>(isProvisional.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedChildrenCompanion(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('clientId: $clientId, ')
          ..write('medicalRecordId: $medicalRecordId, ')
          ..write('nik: $nik, ')
          ..write('fullName: $fullName, ')
          ..write('wilayahId: $wilayahId, ')
          ..write('version: $version, ')
          ..write('isProvisional: $isProvisional, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedVisitsTable extends CachedVisits
    with TableInfo<$CachedVisitsTable, CachedVisit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedVisitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localIdMeta = const VerificationMeta(
    'localId',
  );
  @override
  late final GeneratedColumn<String> localId = GeneratedColumn<String>(
    'local_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _clientIdMeta = const VerificationMeta(
    'clientId',
  );
  @override
  late final GeneratedColumn<String> clientId = GeneratedColumn<String>(
    'client_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _childServerIdMeta = const VerificationMeta(
    'childServerId',
  );
  @override
  late final GeneratedColumn<String> childServerId = GeneratedColumn<String>(
    'child_server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _childClientIdMeta = const VerificationMeta(
    'childClientId',
  );
  @override
  late final GeneratedColumn<String> childClientId = GeneratedColumn<String>(
    'child_client_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _childMedicalRecordIdMeta =
      const VerificationMeta('childMedicalRecordId');
  @override
  late final GeneratedColumn<String> childMedicalRecordId =
      GeneratedColumn<String>(
        'child_medical_record_id',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _facilityIdMeta = const VerificationMeta(
    'facilityId',
  );
  @override
  late final GeneratedColumn<String> facilityId = GeneratedColumn<String>(
    'facility_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _visitDateMeta = const VerificationMeta(
    'visitDate',
  );
  @override
  late final GeneratedColumn<String> visitDate = GeneratedColumn<String>(
    'visit_date',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<int> version = GeneratedColumn<int>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _rawJsonMeta = const VerificationMeta(
    'rawJson',
  );
  @override
  late final GeneratedColumn<String> rawJson = GeneratedColumn<String>(
    'raw_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localId,
    serverId,
    clientId,
    childServerId,
    childClientId,
    childMedicalRecordId,
    facilityId,
    visitDate,
    status,
    version,
    rawJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'visits';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedVisit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_id')) {
      context.handle(
        _localIdMeta,
        localId.isAcceptableOrUnknown(data['local_id']!, _localIdMeta),
      );
    } else if (isInserting) {
      context.missing(_localIdMeta);
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('client_id')) {
      context.handle(
        _clientIdMeta,
        clientId.isAcceptableOrUnknown(data['client_id']!, _clientIdMeta),
      );
    }
    if (data.containsKey('child_server_id')) {
      context.handle(
        _childServerIdMeta,
        childServerId.isAcceptableOrUnknown(
          data['child_server_id']!,
          _childServerIdMeta,
        ),
      );
    }
    if (data.containsKey('child_client_id')) {
      context.handle(
        _childClientIdMeta,
        childClientId.isAcceptableOrUnknown(
          data['child_client_id']!,
          _childClientIdMeta,
        ),
      );
    }
    if (data.containsKey('child_medical_record_id')) {
      context.handle(
        _childMedicalRecordIdMeta,
        childMedicalRecordId.isAcceptableOrUnknown(
          data['child_medical_record_id']!,
          _childMedicalRecordIdMeta,
        ),
      );
    }
    if (data.containsKey('facility_id')) {
      context.handle(
        _facilityIdMeta,
        facilityId.isAcceptableOrUnknown(data['facility_id']!, _facilityIdMeta),
      );
    }
    if (data.containsKey('visit_date')) {
      context.handle(
        _visitDateMeta,
        visitDate.isAcceptableOrUnknown(data['visit_date']!, _visitDateMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    }
    if (data.containsKey('raw_json')) {
      context.handle(
        _rawJsonMeta,
        rawJson.isAcceptableOrUnknown(data['raw_json']!, _rawJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_rawJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localId};
  @override
  CachedVisit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedVisit(
      localId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_id'],
      )!,
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      clientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}client_id'],
      ),
      childServerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_server_id'],
      ),
      childClientId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_client_id'],
      ),
      childMedicalRecordId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}child_medical_record_id'],
      ),
      facilityId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}facility_id'],
      ),
      visitDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visit_date'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}version'],
      )!,
      rawJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}raw_json'],
      )!,
    );
  }

  @override
  $CachedVisitsTable createAlias(String alias) {
    return $CachedVisitsTable(attachedDatabase, alias);
  }
}

class CachedVisit extends DataClass implements Insertable<CachedVisit> {
  final String localId;
  final String? serverId;
  final String? clientId;
  final String? childServerId;
  final String? childClientId;
  final String? childMedicalRecordId;
  final String? facilityId;
  final String? visitDate;
  final String? status;
  final int version;
  final String rawJson;
  const CachedVisit({
    required this.localId,
    this.serverId,
    this.clientId,
    this.childServerId,
    this.childClientId,
    this.childMedicalRecordId,
    this.facilityId,
    this.visitDate,
    this.status,
    required this.version,
    required this.rawJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_id'] = Variable<String>(localId);
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    if (!nullToAbsent || clientId != null) {
      map['client_id'] = Variable<String>(clientId);
    }
    if (!nullToAbsent || childServerId != null) {
      map['child_server_id'] = Variable<String>(childServerId);
    }
    if (!nullToAbsent || childClientId != null) {
      map['child_client_id'] = Variable<String>(childClientId);
    }
    if (!nullToAbsent || childMedicalRecordId != null) {
      map['child_medical_record_id'] = Variable<String>(childMedicalRecordId);
    }
    if (!nullToAbsent || facilityId != null) {
      map['facility_id'] = Variable<String>(facilityId);
    }
    if (!nullToAbsent || visitDate != null) {
      map['visit_date'] = Variable<String>(visitDate);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    map['version'] = Variable<int>(version);
    map['raw_json'] = Variable<String>(rawJson);
    return map;
  }

  CachedVisitsCompanion toCompanion(bool nullToAbsent) {
    return CachedVisitsCompanion(
      localId: Value(localId),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      clientId: clientId == null && nullToAbsent
          ? const Value.absent()
          : Value(clientId),
      childServerId: childServerId == null && nullToAbsent
          ? const Value.absent()
          : Value(childServerId),
      childClientId: childClientId == null && nullToAbsent
          ? const Value.absent()
          : Value(childClientId),
      childMedicalRecordId: childMedicalRecordId == null && nullToAbsent
          ? const Value.absent()
          : Value(childMedicalRecordId),
      facilityId: facilityId == null && nullToAbsent
          ? const Value.absent()
          : Value(facilityId),
      visitDate: visitDate == null && nullToAbsent
          ? const Value.absent()
          : Value(visitDate),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      version: Value(version),
      rawJson: Value(rawJson),
    );
  }

  factory CachedVisit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedVisit(
      localId: serializer.fromJson<String>(json['localId']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      clientId: serializer.fromJson<String?>(json['clientId']),
      childServerId: serializer.fromJson<String?>(json['childServerId']),
      childClientId: serializer.fromJson<String?>(json['childClientId']),
      childMedicalRecordId: serializer.fromJson<String?>(
        json['childMedicalRecordId'],
      ),
      facilityId: serializer.fromJson<String?>(json['facilityId']),
      visitDate: serializer.fromJson<String?>(json['visitDate']),
      status: serializer.fromJson<String?>(json['status']),
      version: serializer.fromJson<int>(json['version']),
      rawJson: serializer.fromJson<String>(json['rawJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localId': serializer.toJson<String>(localId),
      'serverId': serializer.toJson<String?>(serverId),
      'clientId': serializer.toJson<String?>(clientId),
      'childServerId': serializer.toJson<String?>(childServerId),
      'childClientId': serializer.toJson<String?>(childClientId),
      'childMedicalRecordId': serializer.toJson<String?>(childMedicalRecordId),
      'facilityId': serializer.toJson<String?>(facilityId),
      'visitDate': serializer.toJson<String?>(visitDate),
      'status': serializer.toJson<String?>(status),
      'version': serializer.toJson<int>(version),
      'rawJson': serializer.toJson<String>(rawJson),
    };
  }

  CachedVisit copyWith({
    String? localId,
    Value<String?> serverId = const Value.absent(),
    Value<String?> clientId = const Value.absent(),
    Value<String?> childServerId = const Value.absent(),
    Value<String?> childClientId = const Value.absent(),
    Value<String?> childMedicalRecordId = const Value.absent(),
    Value<String?> facilityId = const Value.absent(),
    Value<String?> visitDate = const Value.absent(),
    Value<String?> status = const Value.absent(),
    int? version,
    String? rawJson,
  }) => CachedVisit(
    localId: localId ?? this.localId,
    serverId: serverId.present ? serverId.value : this.serverId,
    clientId: clientId.present ? clientId.value : this.clientId,
    childServerId: childServerId.present
        ? childServerId.value
        : this.childServerId,
    childClientId: childClientId.present
        ? childClientId.value
        : this.childClientId,
    childMedicalRecordId: childMedicalRecordId.present
        ? childMedicalRecordId.value
        : this.childMedicalRecordId,
    facilityId: facilityId.present ? facilityId.value : this.facilityId,
    visitDate: visitDate.present ? visitDate.value : this.visitDate,
    status: status.present ? status.value : this.status,
    version: version ?? this.version,
    rawJson: rawJson ?? this.rawJson,
  );
  CachedVisit copyWithCompanion(CachedVisitsCompanion data) {
    return CachedVisit(
      localId: data.localId.present ? data.localId.value : this.localId,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      clientId: data.clientId.present ? data.clientId.value : this.clientId,
      childServerId: data.childServerId.present
          ? data.childServerId.value
          : this.childServerId,
      childClientId: data.childClientId.present
          ? data.childClientId.value
          : this.childClientId,
      childMedicalRecordId: data.childMedicalRecordId.present
          ? data.childMedicalRecordId.value
          : this.childMedicalRecordId,
      facilityId: data.facilityId.present
          ? data.facilityId.value
          : this.facilityId,
      visitDate: data.visitDate.present ? data.visitDate.value : this.visitDate,
      status: data.status.present ? data.status.value : this.status,
      version: data.version.present ? data.version.value : this.version,
      rawJson: data.rawJson.present ? data.rawJson.value : this.rawJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedVisit(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('clientId: $clientId, ')
          ..write('childServerId: $childServerId, ')
          ..write('childClientId: $childClientId, ')
          ..write('childMedicalRecordId: $childMedicalRecordId, ')
          ..write('facilityId: $facilityId, ')
          ..write('visitDate: $visitDate, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('rawJson: $rawJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    localId,
    serverId,
    clientId,
    childServerId,
    childClientId,
    childMedicalRecordId,
    facilityId,
    visitDate,
    status,
    version,
    rawJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedVisit &&
          other.localId == this.localId &&
          other.serverId == this.serverId &&
          other.clientId == this.clientId &&
          other.childServerId == this.childServerId &&
          other.childClientId == this.childClientId &&
          other.childMedicalRecordId == this.childMedicalRecordId &&
          other.facilityId == this.facilityId &&
          other.visitDate == this.visitDate &&
          other.status == this.status &&
          other.version == this.version &&
          other.rawJson == this.rawJson);
}

class CachedVisitsCompanion extends UpdateCompanion<CachedVisit> {
  final Value<String> localId;
  final Value<String?> serverId;
  final Value<String?> clientId;
  final Value<String?> childServerId;
  final Value<String?> childClientId;
  final Value<String?> childMedicalRecordId;
  final Value<String?> facilityId;
  final Value<String?> visitDate;
  final Value<String?> status;
  final Value<int> version;
  final Value<String> rawJson;
  final Value<int> rowid;
  const CachedVisitsCompanion({
    this.localId = const Value.absent(),
    this.serverId = const Value.absent(),
    this.clientId = const Value.absent(),
    this.childServerId = const Value.absent(),
    this.childClientId = const Value.absent(),
    this.childMedicalRecordId = const Value.absent(),
    this.facilityId = const Value.absent(),
    this.visitDate = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    this.rawJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedVisitsCompanion.insert({
    required String localId,
    this.serverId = const Value.absent(),
    this.clientId = const Value.absent(),
    this.childServerId = const Value.absent(),
    this.childClientId = const Value.absent(),
    this.childMedicalRecordId = const Value.absent(),
    this.facilityId = const Value.absent(),
    this.visitDate = const Value.absent(),
    this.status = const Value.absent(),
    this.version = const Value.absent(),
    required String rawJson,
    this.rowid = const Value.absent(),
  }) : localId = Value(localId),
       rawJson = Value(rawJson);
  static Insertable<CachedVisit> custom({
    Expression<String>? localId,
    Expression<String>? serverId,
    Expression<String>? clientId,
    Expression<String>? childServerId,
    Expression<String>? childClientId,
    Expression<String>? childMedicalRecordId,
    Expression<String>? facilityId,
    Expression<String>? visitDate,
    Expression<String>? status,
    Expression<int>? version,
    Expression<String>? rawJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localId != null) 'local_id': localId,
      if (serverId != null) 'server_id': serverId,
      if (clientId != null) 'client_id': clientId,
      if (childServerId != null) 'child_server_id': childServerId,
      if (childClientId != null) 'child_client_id': childClientId,
      if (childMedicalRecordId != null)
        'child_medical_record_id': childMedicalRecordId,
      if (facilityId != null) 'facility_id': facilityId,
      if (visitDate != null) 'visit_date': visitDate,
      if (status != null) 'status': status,
      if (version != null) 'version': version,
      if (rawJson != null) 'raw_json': rawJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedVisitsCompanion copyWith({
    Value<String>? localId,
    Value<String?>? serverId,
    Value<String?>? clientId,
    Value<String?>? childServerId,
    Value<String?>? childClientId,
    Value<String?>? childMedicalRecordId,
    Value<String?>? facilityId,
    Value<String?>? visitDate,
    Value<String?>? status,
    Value<int>? version,
    Value<String>? rawJson,
    Value<int>? rowid,
  }) {
    return CachedVisitsCompanion(
      localId: localId ?? this.localId,
      serverId: serverId ?? this.serverId,
      clientId: clientId ?? this.clientId,
      childServerId: childServerId ?? this.childServerId,
      childClientId: childClientId ?? this.childClientId,
      childMedicalRecordId: childMedicalRecordId ?? this.childMedicalRecordId,
      facilityId: facilityId ?? this.facilityId,
      visitDate: visitDate ?? this.visitDate,
      status: status ?? this.status,
      version: version ?? this.version,
      rawJson: rawJson ?? this.rawJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localId.present) {
      map['local_id'] = Variable<String>(localId.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (clientId.present) {
      map['client_id'] = Variable<String>(clientId.value);
    }
    if (childServerId.present) {
      map['child_server_id'] = Variable<String>(childServerId.value);
    }
    if (childClientId.present) {
      map['child_client_id'] = Variable<String>(childClientId.value);
    }
    if (childMedicalRecordId.present) {
      map['child_medical_record_id'] = Variable<String>(
        childMedicalRecordId.value,
      );
    }
    if (facilityId.present) {
      map['facility_id'] = Variable<String>(facilityId.value);
    }
    if (visitDate.present) {
      map['visit_date'] = Variable<String>(visitDate.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (version.present) {
      map['version'] = Variable<int>(version.value);
    }
    if (rawJson.present) {
      map['raw_json'] = Variable<String>(rawJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedVisitsCompanion(')
          ..write('localId: $localId, ')
          ..write('serverId: $serverId, ')
          ..write('clientId: $clientId, ')
          ..write('childServerId: $childServerId, ')
          ..write('childClientId: $childClientId, ')
          ..write('childMedicalRecordId: $childMedicalRecordId, ')
          ..write('facilityId: $facilityId, ')
          ..write('visitDate: $visitDate, ')
          ..write('status: $status, ')
          ..write('version: $version, ')
          ..write('rawJson: $rawJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReadCacheTable extends ReadCache
    with TableInfo<$ReadCacheTable, ReadCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReadCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _cacheKeyMeta = const VerificationMeta(
    'cacheKey',
  );
  @override
  late final GeneratedColumn<String> cacheKey = GeneratedColumn<String>(
    'cache_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [cacheKey, payloadJson, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'read_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReadCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('cache_key')) {
      context.handle(
        _cacheKeyMeta,
        cacheKey.isAcceptableOrUnknown(data['cache_key']!, _cacheKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_cacheKeyMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {cacheKey};
  @override
  ReadCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReadCacheData(
      cacheKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cache_key'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $ReadCacheTable createAlias(String alias) {
    return $ReadCacheTable(attachedDatabase, alias);
  }
}

class ReadCacheData extends DataClass implements Insertable<ReadCacheData> {
  final String cacheKey;
  final String payloadJson;
  final DateTime fetchedAt;
  const ReadCacheData({
    required this.cacheKey,
    required this.payloadJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['cache_key'] = Variable<String>(cacheKey);
    map['payload_json'] = Variable<String>(payloadJson);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  ReadCacheCompanion toCompanion(bool nullToAbsent) {
    return ReadCacheCompanion(
      cacheKey: Value(cacheKey),
      payloadJson: Value(payloadJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory ReadCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReadCacheData(
      cacheKey: serializer.fromJson<String>(json['cacheKey']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'cacheKey': serializer.toJson<String>(cacheKey),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  ReadCacheData copyWith({
    String? cacheKey,
    String? payloadJson,
    DateTime? fetchedAt,
  }) => ReadCacheData(
    cacheKey: cacheKey ?? this.cacheKey,
    payloadJson: payloadJson ?? this.payloadJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  ReadCacheData copyWithCompanion(ReadCacheCompanion data) {
    return ReadCacheData(
      cacheKey: data.cacheKey.present ? data.cacheKey.value : this.cacheKey,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReadCacheData(')
          ..write('cacheKey: $cacheKey, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(cacheKey, payloadJson, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReadCacheData &&
          other.cacheKey == this.cacheKey &&
          other.payloadJson == this.payloadJson &&
          other.fetchedAt == this.fetchedAt);
}

class ReadCacheCompanion extends UpdateCompanion<ReadCacheData> {
  final Value<String> cacheKey;
  final Value<String> payloadJson;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const ReadCacheCompanion({
    this.cacheKey = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ReadCacheCompanion.insert({
    required String cacheKey,
    required String payloadJson,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : cacheKey = Value(cacheKey),
       payloadJson = Value(payloadJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<ReadCacheData> custom({
    Expression<String>? cacheKey,
    Expression<String>? payloadJson,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (cacheKey != null) 'cache_key': cacheKey,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ReadCacheCompanion copyWith({
    Value<String>? cacheKey,
    Value<String>? payloadJson,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return ReadCacheCompanion(
      cacheKey: cacheKey ?? this.cacheKey,
      payloadJson: payloadJson ?? this.payloadJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (cacheKey.present) {
      map['cache_key'] = Variable<String>(cacheKey.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReadCacheCompanion(')
          ..write('cacheKey: $cacheKey, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $SyncStatesTable syncStates = $SyncStatesTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $CachedVaccinesTable cachedVaccines = $CachedVaccinesTable(this);
  late final $CachedReactionTypesTable cachedReactionTypes =
      $CachedReactionTypesTable(this);
  late final $CachedWilayahTable cachedWilayah = $CachedWilayahTable(this);
  late final $CachedFacilitiesTable cachedFacilities = $CachedFacilitiesTable(
    this,
  );
  late final $CachedPosyanduSchedulesTable cachedPosyanduSchedules =
      $CachedPosyanduSchedulesTable(this);
  late final $CachedChildrenTable cachedChildren = $CachedChildrenTable(this);
  late final $CachedVisitsTable cachedVisits = $CachedVisitsTable(this);
  late final $ReadCacheTable readCache = $ReadCacheTable(this);
  late final Index idxSyncOutboxUserStatusSeq = Index(
    'idx_sync_outbox_user_status_seq',
    'CREATE INDEX idx_sync_outbox_user_status_seq ON sync_outbox (user_id, status, seq)',
  );
  late final Index idxChildrenClientId = Index(
    'idx_children_client_id',
    'CREATE INDEX idx_children_client_id ON children (client_id)',
  );
  late final Index idxChildrenMedicalRecordId = Index(
    'idx_children_medical_record_id',
    'CREATE INDEX idx_children_medical_record_id ON children (medical_record_id)',
  );
  late final Index idxVisitsChildServerId = Index(
    'idx_visits_child_server_id',
    'CREATE INDEX idx_visits_child_server_id ON visits (child_server_id)',
  );
  late final Index idxVisitsChildClientId = Index(
    'idx_visits_child_client_id',
    'CREATE INDEX idx_visits_child_client_id ON visits (child_client_id)',
  );
  late final Index idxVisitsClientId = Index(
    'idx_visits_client_id',
    'CREATE INDEX idx_visits_client_id ON visits (client_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    syncStates,
    syncOutbox,
    cachedVaccines,
    cachedReactionTypes,
    cachedWilayah,
    cachedFacilities,
    cachedPosyanduSchedules,
    cachedChildren,
    cachedVisits,
    readCache,
    idxSyncOutboxUserStatusSeq,
    idxChildrenClientId,
    idxChildrenMedicalRecordId,
    idxVisitsChildServerId,
    idxVisitsChildClientId,
    idxVisitsClientId,
  ];
}

typedef $$SyncStatesTableCreateCompanionBuilder = SyncStatesCompanion Function({
  Value<int> id,
  required String userId,
  Value<String?> cursor,
  Value<DateTime?> lastSyncedAt,
  Value<bool> resetPending,
});
typedef $$SyncStatesTableUpdateCompanionBuilder = SyncStatesCompanion Function({
  Value<int> id,
  Value<String> userId,
  Value<String?> cursor,
  Value<DateTime?> lastSyncedAt,
  Value<bool> resetPending,
});

class $$SyncStatesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get resetPending => $composableBuilder(
    column: $table.resetPending,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncStatesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cursor => $composableBuilder(
    column: $table.cursor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get resetPending => $composableBuilder(
    column: $table.resetPending,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncStatesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStatesTable> {
  $$SyncStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get cursor =>
      $composableBuilder(column: $table.cursor, builder: (column) => column);

  GeneratedColumn<DateTime> get lastSyncedAt => $composableBuilder(
    column: $table.lastSyncedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get resetPending => $composableBuilder(
    column: $table.resetPending,
    builder: (column) => column,
  );
}

class $$SyncStatesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncStatesTable,
          SyncState,
          $$SyncStatesTableFilterComposer,
          $$SyncStatesTableOrderingComposer,
          $$SyncStatesTableAnnotationComposer,
          $$SyncStatesTableCreateCompanionBuilder,
          $$SyncStatesTableUpdateCompanionBuilder,
          (
            SyncState,
            BaseReferences<_$AppDatabase, $SyncStatesTable, SyncState>,
          ),
          SyncState,
          PrefetchHooks Function()
        > {
  $$SyncStatesTableTableManager(_$AppDatabase db, $SyncStatesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String?> cursor = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<bool> resetPending = const Value.absent(),
              }) => SyncStatesCompanion(
                id: id,
                userId: userId,
                cursor: cursor,
                lastSyncedAt: lastSyncedAt,
                resetPending: resetPending,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String userId,
                Value<String?> cursor = const Value.absent(),
                Value<DateTime?> lastSyncedAt = const Value.absent(),
                Value<bool> resetPending = const Value.absent(),
              }) => SyncStatesCompanion.insert(
                id: id,
                userId: userId,
                cursor: cursor,
                lastSyncedAt: lastSyncedAt,
                resetPending: resetPending,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncStatesTable, SyncState>(table),
                  BaseReferences<_$AppDatabase, $SyncStatesTable, SyncState>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncStatesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncStatesTable,
      SyncState,
      $$SyncStatesTableFilterComposer,
      $$SyncStatesTableOrderingComposer,
      $$SyncStatesTableAnnotationComposer,
      $$SyncStatesTableCreateCompanionBuilder,
      $$SyncStatesTableUpdateCompanionBuilder,
      (SyncState, BaseReferences<_$AppDatabase, $SyncStatesTable, SyncState>),
      SyncState,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> seq,
  required String operationId,
  required String userId,
  required String type,
  Value<String?> targetClientId,
  Value<String?> targetServerId,
  Value<int?> baseVersion,
  required String payloadJson,
  Value<String> status,
  Value<String?> errorCode,
  Value<String?> errorMessage,
  Value<String?> serverRecordJson,
  Value<String?> existingImmunizationsJson,
  Value<int> retryCount,
  Value<DateTime?> nextRetryAt,
  Value<DateTime> createdAt,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> seq,
  Value<String> operationId,
  Value<String> userId,
  Value<String> type,
  Value<String?> targetClientId,
  Value<String?> targetServerId,
  Value<int?> baseVersion,
  Value<String> payloadJson,
  Value<String> status,
  Value<String?> errorCode,
  Value<String?> errorMessage,
  Value<String?> serverRecordJson,
  Value<String?> existingImmunizationsJson,
  Value<int> retryCount,
  Value<DateTime?> nextRetryAt,
  Value<DateTime> createdAt,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetClientId => $composableBuilder(
    column: $table.targetClientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get targetServerId => $composableBuilder(
    column: $table.targetServerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get baseVersion => $composableBuilder(
    column: $table.baseVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverRecordJson => $composableBuilder(
    column: $table.serverRecordJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get existingImmunizationsJson => $composableBuilder(
    column: $table.existingImmunizationsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get seq => $composableBuilder(
    column: $table.seq,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get userId => $composableBuilder(
    column: $table.userId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetClientId => $composableBuilder(
    column: $table.targetClientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get targetServerId => $composableBuilder(
    column: $table.targetServerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get baseVersion => $composableBuilder(
    column: $table.baseVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorCode => $composableBuilder(
    column: $table.errorCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverRecordJson => $composableBuilder(
    column: $table.serverRecordJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get existingImmunizationsJson => $composableBuilder(
    column: $table.existingImmunizationsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get seq =>
      $composableBuilder(column: $table.seq, builder: (column) => column);

  GeneratedColumn<String> get operationId => $composableBuilder(
    column: $table.operationId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get userId =>
      $composableBuilder(column: $table.userId, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get targetClientId => $composableBuilder(
    column: $table.targetClientId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get targetServerId => $composableBuilder(
    column: $table.targetServerId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get baseVersion => $composableBuilder(
    column: $table.baseVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get errorCode =>
      $composableBuilder(column: $table.errorCode, builder: (column) => column);

  GeneratedColumn<String> get errorMessage => $composableBuilder(
    column: $table.errorMessage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverRecordJson => $composableBuilder(
    column: $table.serverRecordJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get existingImmunizationsJson => $composableBuilder(
    column: $table.existingImmunizationsJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retryCount => $composableBuilder(
    column: $table.retryCount,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SyncOutboxTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxTable,
          SyncOutboxData,
          $$SyncOutboxTableFilterComposer,
          $$SyncOutboxTableOrderingComposer,
          $$SyncOutboxTableAnnotationComposer,
          $$SyncOutboxTableCreateCompanionBuilder,
          $$SyncOutboxTableUpdateCompanionBuilder,
          (
            SyncOutboxData,
            BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxData>,
          ),
          SyncOutboxData,
          PrefetchHooks Function()
        > {
  $$SyncOutboxTableTableManager(_$AppDatabase db, $SyncOutboxTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                Value<String> operationId = const Value.absent(),
                Value<String> userId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String?> targetClientId = const Value.absent(),
                Value<String?> targetServerId = const Value.absent(),
                Value<int?> baseVersion = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<String?> serverRecordJson = const Value.absent(),
                Value<String?> existingImmunizationsJson = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncOutboxCompanion(
                seq: seq,
                operationId: operationId,
                userId: userId,
                type: type,
                targetClientId: targetClientId,
                targetServerId: targetServerId,
                baseVersion: baseVersion,
                payloadJson: payloadJson,
                status: status,
                errorCode: errorCode,
                errorMessage: errorMessage,
                serverRecordJson: serverRecordJson,
                existingImmunizationsJson: existingImmunizationsJson,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> seq = const Value.absent(),
                required String operationId,
                required String userId,
                required String type,
                Value<String?> targetClientId = const Value.absent(),
                Value<String?> targetServerId = const Value.absent(),
                Value<int?> baseVersion = const Value.absent(),
                required String payloadJson,
                Value<String> status = const Value.absent(),
                Value<String?> errorCode = const Value.absent(),
                Value<String?> errorMessage = const Value.absent(),
                Value<String?> serverRecordJson = const Value.absent(),
                Value<String?> existingImmunizationsJson = const Value.absent(),
                Value<int> retryCount = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => SyncOutboxCompanion.insert(
                seq: seq,
                operationId: operationId,
                userId: userId,
                type: type,
                targetClientId: targetClientId,
                targetServerId: targetServerId,
                baseVersion: baseVersion,
                payloadJson: payloadJson,
                status: status,
                errorCode: errorCode,
                errorMessage: errorMessage,
                serverRecordJson: serverRecordJson,
                existingImmunizationsJson: existingImmunizationsJson,
                retryCount: retryCount,
                nextRetryAt: nextRetryAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxTable, SyncOutboxData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncOutboxTable,
                    SyncOutboxData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxTable,
      SyncOutboxData,
      $$SyncOutboxTableFilterComposer,
      $$SyncOutboxTableOrderingComposer,
      $$SyncOutboxTableAnnotationComposer,
      $$SyncOutboxTableCreateCompanionBuilder,
      $$SyncOutboxTableUpdateCompanionBuilder,
      (
        SyncOutboxData,
        BaseReferences<_$AppDatabase, $SyncOutboxTable, SyncOutboxData>,
      ),
      SyncOutboxData,
      PrefetchHooks Function()
    >;
typedef $$CachedVaccinesTableCreateCompanionBuilder =
    CachedVaccinesCompanion Function({
      required String id,
      required String name,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedVaccinesTableUpdateCompanionBuilder =
    CachedVaccinesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedVaccinesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedVaccinesTable> {
  $$CachedVaccinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedVaccinesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedVaccinesTable> {
  $$CachedVaccinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedVaccinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedVaccinesTable> {
  $$CachedVaccinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedVaccinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedVaccinesTable,
          CachedVaccine,
          $$CachedVaccinesTableFilterComposer,
          $$CachedVaccinesTableOrderingComposer,
          $$CachedVaccinesTableAnnotationComposer,
          $$CachedVaccinesTableCreateCompanionBuilder,
          $$CachedVaccinesTableUpdateCompanionBuilder,
          (
            CachedVaccine,
            BaseReferences<_$AppDatabase, $CachedVaccinesTable, CachedVaccine>,
          ),
          CachedVaccine,
          PrefetchHooks Function()
        > {
  $$CachedVaccinesTableTableManager(
    _$AppDatabase db,
    $CachedVaccinesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedVaccinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedVaccinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedVaccinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedVaccinesCompanion(
                id: id,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedVaccinesCompanion.insert(
                id: id,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedVaccinesTable, CachedVaccine>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedVaccinesTable,
                    CachedVaccine
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedVaccinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedVaccinesTable,
      CachedVaccine,
      $$CachedVaccinesTableFilterComposer,
      $$CachedVaccinesTableOrderingComposer,
      $$CachedVaccinesTableAnnotationComposer,
      $$CachedVaccinesTableCreateCompanionBuilder,
      $$CachedVaccinesTableUpdateCompanionBuilder,
      (
        CachedVaccine,
        BaseReferences<_$AppDatabase, $CachedVaccinesTable, CachedVaccine>,
      ),
      CachedVaccine,
      PrefetchHooks Function()
    >;
typedef $$CachedReactionTypesTableCreateCompanionBuilder =
    CachedReactionTypesCompanion Function({
      required String id,
      required String name,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedReactionTypesTableUpdateCompanionBuilder =
    CachedReactionTypesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedReactionTypesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedReactionTypesTable> {
  $$CachedReactionTypesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedReactionTypesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedReactionTypesTable> {
  $$CachedReactionTypesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedReactionTypesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedReactionTypesTable> {
  $$CachedReactionTypesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedReactionTypesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedReactionTypesTable,
          CachedReactionType,
          $$CachedReactionTypesTableFilterComposer,
          $$CachedReactionTypesTableOrderingComposer,
          $$CachedReactionTypesTableAnnotationComposer,
          $$CachedReactionTypesTableCreateCompanionBuilder,
          $$CachedReactionTypesTableUpdateCompanionBuilder,
          (
            CachedReactionType,
            BaseReferences<
              _$AppDatabase,
              $CachedReactionTypesTable,
              CachedReactionType
            >,
          ),
          CachedReactionType,
          PrefetchHooks Function()
        > {
  $$CachedReactionTypesTableTableManager(
    _$AppDatabase db,
    $CachedReactionTypesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedReactionTypesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedReactionTypesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedReactionTypesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedReactionTypesCompanion(
                id: id,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedReactionTypesCompanion.insert(
                id: id,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedReactionTypesTable, CachedReactionType>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedReactionTypesTable,
                    CachedReactionType
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedReactionTypesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedReactionTypesTable,
      CachedReactionType,
      $$CachedReactionTypesTableFilterComposer,
      $$CachedReactionTypesTableOrderingComposer,
      $$CachedReactionTypesTableAnnotationComposer,
      $$CachedReactionTypesTableCreateCompanionBuilder,
      $$CachedReactionTypesTableUpdateCompanionBuilder,
      (
        CachedReactionType,
        BaseReferences<
          _$AppDatabase,
          $CachedReactionTypesTable,
          CachedReactionType
        >,
      ),
      CachedReactionType,
      PrefetchHooks Function()
    >;
typedef $$CachedWilayahTableCreateCompanionBuilder =
    CachedWilayahCompanion Function({
      required String id,
      Value<String?> parentId,
      Value<String?> level,
      required String name,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedWilayahTableUpdateCompanionBuilder =
    CachedWilayahCompanion Function({
      Value<String> id,
      Value<String?> parentId,
      Value<String?> level,
      Value<String> name,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedWilayahTableFilterComposer
    extends Composer<_$AppDatabase, $CachedWilayahTable> {
  $$CachedWilayahTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedWilayahTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedWilayahTable> {
  $$CachedWilayahTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get parentId => $composableBuilder(
    column: $table.parentId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get level => $composableBuilder(
    column: $table.level,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedWilayahTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedWilayahTable> {
  $$CachedWilayahTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get parentId =>
      $composableBuilder(column: $table.parentId, builder: (column) => column);

  GeneratedColumn<String> get level =>
      $composableBuilder(column: $table.level, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedWilayahTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedWilayahTable,
          CachedWilayahData,
          $$CachedWilayahTableFilterComposer,
          $$CachedWilayahTableOrderingComposer,
          $$CachedWilayahTableAnnotationComposer,
          $$CachedWilayahTableCreateCompanionBuilder,
          $$CachedWilayahTableUpdateCompanionBuilder,
          (
            CachedWilayahData,
            BaseReferences<
              _$AppDatabase,
              $CachedWilayahTable,
              CachedWilayahData
            >,
          ),
          CachedWilayahData,
          PrefetchHooks Function()
        > {
  $$CachedWilayahTableTableManager(_$AppDatabase db, $CachedWilayahTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedWilayahTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedWilayahTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedWilayahTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> parentId = const Value.absent(),
                Value<String?> level = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedWilayahCompanion(
                id: id,
                parentId: parentId,
                level: level,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> parentId = const Value.absent(),
                Value<String?> level = const Value.absent(),
                required String name,
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedWilayahCompanion.insert(
                id: id,
                parentId: parentId,
                level: level,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedWilayahTable, CachedWilayahData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedWilayahTable,
                    CachedWilayahData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedWilayahTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedWilayahTable,
      CachedWilayahData,
      $$CachedWilayahTableFilterComposer,
      $$CachedWilayahTableOrderingComposer,
      $$CachedWilayahTableAnnotationComposer,
      $$CachedWilayahTableCreateCompanionBuilder,
      $$CachedWilayahTableUpdateCompanionBuilder,
      (
        CachedWilayahData,
        BaseReferences<_$AppDatabase, $CachedWilayahTable, CachedWilayahData>,
      ),
      CachedWilayahData,
      PrefetchHooks Function()
    >;
typedef $$CachedFacilitiesTableCreateCompanionBuilder =
    CachedFacilitiesCompanion Function({
      required String id,
      required String name,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedFacilitiesTableUpdateCompanionBuilder =
    CachedFacilitiesCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedFacilitiesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedFacilitiesTable> {
  $$CachedFacilitiesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFacilitiesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedFacilitiesTable> {
  $$CachedFacilitiesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFacilitiesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedFacilitiesTable> {
  $$CachedFacilitiesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedFacilitiesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedFacilitiesTable,
          CachedFacility,
          $$CachedFacilitiesTableFilterComposer,
          $$CachedFacilitiesTableOrderingComposer,
          $$CachedFacilitiesTableAnnotationComposer,
          $$CachedFacilitiesTableCreateCompanionBuilder,
          $$CachedFacilitiesTableUpdateCompanionBuilder,
          (
            CachedFacility,
            BaseReferences<
              _$AppDatabase,
              $CachedFacilitiesTable,
              CachedFacility
            >,
          ),
          CachedFacility,
          PrefetchHooks Function()
        > {
  $$CachedFacilitiesTableTableManager(
    _$AppDatabase db,
    $CachedFacilitiesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFacilitiesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFacilitiesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFacilitiesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFacilitiesCompanion(
                id: id,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedFacilitiesCompanion.insert(
                id: id,
                name: name,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedFacilitiesTable, CachedFacility>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedFacilitiesTable,
                    CachedFacility
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFacilitiesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedFacilitiesTable,
      CachedFacility,
      $$CachedFacilitiesTableFilterComposer,
      $$CachedFacilitiesTableOrderingComposer,
      $$CachedFacilitiesTableAnnotationComposer,
      $$CachedFacilitiesTableCreateCompanionBuilder,
      $$CachedFacilitiesTableUpdateCompanionBuilder,
      (
        CachedFacility,
        BaseReferences<_$AppDatabase, $CachedFacilitiesTable, CachedFacility>,
      ),
      CachedFacility,
      PrefetchHooks Function()
    >;
typedef $$CachedPosyanduSchedulesTableCreateCompanionBuilder =
    CachedPosyanduSchedulesCompanion Function({
      required String id,
      Value<String?> facilityId,
      Value<String?> scheduledDate,
      Value<String?> status,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedPosyanduSchedulesTableUpdateCompanionBuilder =
    CachedPosyanduSchedulesCompanion Function({
      Value<String> id,
      Value<String?> facilityId,
      Value<String?> scheduledDate,
      Value<String?> status,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedPosyanduSchedulesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedPosyanduSchedulesTable> {
  $$CachedPosyanduSchedulesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get facilityId => $composableBuilder(
    column: $table.facilityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedPosyanduSchedulesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedPosyanduSchedulesTable> {
  $$CachedPosyanduSchedulesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get facilityId => $composableBuilder(
    column: $table.facilityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedPosyanduSchedulesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedPosyanduSchedulesTable> {
  $$CachedPosyanduSchedulesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get facilityId => $composableBuilder(
    column: $table.facilityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduledDate => $composableBuilder(
    column: $table.scheduledDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedPosyanduSchedulesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedPosyanduSchedulesTable,
          CachedPosyanduSchedule,
          $$CachedPosyanduSchedulesTableFilterComposer,
          $$CachedPosyanduSchedulesTableOrderingComposer,
          $$CachedPosyanduSchedulesTableAnnotationComposer,
          $$CachedPosyanduSchedulesTableCreateCompanionBuilder,
          $$CachedPosyanduSchedulesTableUpdateCompanionBuilder,
          (
            CachedPosyanduSchedule,
            BaseReferences<
              _$AppDatabase,
              $CachedPosyanduSchedulesTable,
              CachedPosyanduSchedule
            >,
          ),
          CachedPosyanduSchedule,
          PrefetchHooks Function()
        > {
  $$CachedPosyanduSchedulesTableTableManager(
    _$AppDatabase db,
    $CachedPosyanduSchedulesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedPosyanduSchedulesTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer: () =>
              $$CachedPosyanduSchedulesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedPosyanduSchedulesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String?> facilityId = const Value.absent(),
                Value<String?> scheduledDate = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedPosyanduSchedulesCompanion(
                id: id,
                facilityId: facilityId,
                scheduledDate: scheduledDate,
                status: status,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                Value<String?> facilityId = const Value.absent(),
                Value<String?> scheduledDate = const Value.absent(),
                Value<String?> status = const Value.absent(),
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedPosyanduSchedulesCompanion.insert(
                id: id,
                facilityId: facilityId,
                scheduledDate: scheduledDate,
                status: status,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $CachedPosyanduSchedulesTable,
                    CachedPosyanduSchedule
                  >(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedPosyanduSchedulesTable,
                    CachedPosyanduSchedule
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedPosyanduSchedulesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedPosyanduSchedulesTable,
      CachedPosyanduSchedule,
      $$CachedPosyanduSchedulesTableFilterComposer,
      $$CachedPosyanduSchedulesTableOrderingComposer,
      $$CachedPosyanduSchedulesTableAnnotationComposer,
      $$CachedPosyanduSchedulesTableCreateCompanionBuilder,
      $$CachedPosyanduSchedulesTableUpdateCompanionBuilder,
      (
        CachedPosyanduSchedule,
        BaseReferences<
          _$AppDatabase,
          $CachedPosyanduSchedulesTable,
          CachedPosyanduSchedule
        >,
      ),
      CachedPosyanduSchedule,
      PrefetchHooks Function()
    >;
typedef $$CachedChildrenTableCreateCompanionBuilder =
    CachedChildrenCompanion Function({
      required String localId,
      Value<String?> serverId,
      Value<String?> clientId,
      Value<String?> medicalRecordId,
      Value<String?> nik,
      required String fullName,
      Value<String?> wilayahId,
      Value<int> version,
      Value<bool> isProvisional,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedChildrenTableUpdateCompanionBuilder =
    CachedChildrenCompanion Function({
      Value<String> localId,
      Value<String?> serverId,
      Value<String?> clientId,
      Value<String?> medicalRecordId,
      Value<String?> nik,
      Value<String> fullName,
      Value<String?> wilayahId,
      Value<int> version,
      Value<bool> isProvisional,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedChildrenTableFilterComposer
    extends Composer<_$AppDatabase, $CachedChildrenTable> {
  $$CachedChildrenTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientId => $composableBuilder(
    column: $table.clientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get medicalRecordId => $composableBuilder(
    column: $table.medicalRecordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nik => $composableBuilder(
    column: $table.nik,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get wilayahId => $composableBuilder(
    column: $table.wilayahId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isProvisional => $composableBuilder(
    column: $table.isProvisional,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedChildrenTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedChildrenTable> {
  $$CachedChildrenTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientId => $composableBuilder(
    column: $table.clientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get medicalRecordId => $composableBuilder(
    column: $table.medicalRecordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nik => $composableBuilder(
    column: $table.nik,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fullName => $composableBuilder(
    column: $table.fullName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get wilayahId => $composableBuilder(
    column: $table.wilayahId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isProvisional => $composableBuilder(
    column: $table.isProvisional,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedChildrenTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedChildrenTable> {
  $$CachedChildrenTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get clientId =>
      $composableBuilder(column: $table.clientId, builder: (column) => column);

  GeneratedColumn<String> get medicalRecordId => $composableBuilder(
    column: $table.medicalRecordId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nik =>
      $composableBuilder(column: $table.nik, builder: (column) => column);

  GeneratedColumn<String> get fullName =>
      $composableBuilder(column: $table.fullName, builder: (column) => column);

  GeneratedColumn<String> get wilayahId =>
      $composableBuilder(column: $table.wilayahId, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<bool> get isProvisional => $composableBuilder(
    column: $table.isProvisional,
    builder: (column) => column,
  );

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedChildrenTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedChildrenTable,
          CachedChildrenData,
          $$CachedChildrenTableFilterComposer,
          $$CachedChildrenTableOrderingComposer,
          $$CachedChildrenTableAnnotationComposer,
          $$CachedChildrenTableCreateCompanionBuilder,
          $$CachedChildrenTableUpdateCompanionBuilder,
          (
            CachedChildrenData,
            BaseReferences<
              _$AppDatabase,
              $CachedChildrenTable,
              CachedChildrenData
            >,
          ),
          CachedChildrenData,
          PrefetchHooks Function()
        > {
  $$CachedChildrenTableTableManager(
    _$AppDatabase db,
    $CachedChildrenTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedChildrenTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedChildrenTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedChildrenTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> clientId = const Value.absent(),
                Value<String?> medicalRecordId = const Value.absent(),
                Value<String?> nik = const Value.absent(),
                Value<String> fullName = const Value.absent(),
                Value<String?> wilayahId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> isProvisional = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedChildrenCompanion(
                localId: localId,
                serverId: serverId,
                clientId: clientId,
                medicalRecordId: medicalRecordId,
                nik: nik,
                fullName: fullName,
                wilayahId: wilayahId,
                version: version,
                isProvisional: isProvisional,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String?> serverId = const Value.absent(),
                Value<String?> clientId = const Value.absent(),
                Value<String?> medicalRecordId = const Value.absent(),
                Value<String?> nik = const Value.absent(),
                required String fullName,
                Value<String?> wilayahId = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<bool> isProvisional = const Value.absent(),
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedChildrenCompanion.insert(
                localId: localId,
                serverId: serverId,
                clientId: clientId,
                medicalRecordId: medicalRecordId,
                nik: nik,
                fullName: fullName,
                wilayahId: wilayahId,
                version: version,
                isProvisional: isProvisional,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedChildrenTable, CachedChildrenData>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedChildrenTable,
                    CachedChildrenData
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedChildrenTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedChildrenTable,
      CachedChildrenData,
      $$CachedChildrenTableFilterComposer,
      $$CachedChildrenTableOrderingComposer,
      $$CachedChildrenTableAnnotationComposer,
      $$CachedChildrenTableCreateCompanionBuilder,
      $$CachedChildrenTableUpdateCompanionBuilder,
      (
        CachedChildrenData,
        BaseReferences<_$AppDatabase, $CachedChildrenTable, CachedChildrenData>,
      ),
      CachedChildrenData,
      PrefetchHooks Function()
    >;
typedef $$CachedVisitsTableCreateCompanionBuilder =
    CachedVisitsCompanion Function({
      required String localId,
      Value<String?> serverId,
      Value<String?> clientId,
      Value<String?> childServerId,
      Value<String?> childClientId,
      Value<String?> childMedicalRecordId,
      Value<String?> facilityId,
      Value<String?> visitDate,
      Value<String?> status,
      Value<int> version,
      required String rawJson,
      Value<int> rowid,
    });
typedef $$CachedVisitsTableUpdateCompanionBuilder =
    CachedVisitsCompanion Function({
      Value<String> localId,
      Value<String?> serverId,
      Value<String?> clientId,
      Value<String?> childServerId,
      Value<String?> childClientId,
      Value<String?> childMedicalRecordId,
      Value<String?> facilityId,
      Value<String?> visitDate,
      Value<String?> status,
      Value<int> version,
      Value<String> rawJson,
      Value<int> rowid,
    });

class $$CachedVisitsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedVisitsTable> {
  $$CachedVisitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get clientId => $composableBuilder(
    column: $table.clientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get childServerId => $composableBuilder(
    column: $table.childServerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get childClientId => $composableBuilder(
    column: $table.childClientId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get childMedicalRecordId => $composableBuilder(
    column: $table.childMedicalRecordId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get facilityId => $composableBuilder(
    column: $table.facilityId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visitDate => $composableBuilder(
    column: $table.visitDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedVisitsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedVisitsTable> {
  $$CachedVisitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localId => $composableBuilder(
    column: $table.localId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get clientId => $composableBuilder(
    column: $table.clientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get childServerId => $composableBuilder(
    column: $table.childServerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get childClientId => $composableBuilder(
    column: $table.childClientId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get childMedicalRecordId => $composableBuilder(
    column: $table.childMedicalRecordId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get facilityId => $composableBuilder(
    column: $table.facilityId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visitDate => $composableBuilder(
    column: $table.visitDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rawJson => $composableBuilder(
    column: $table.rawJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedVisitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedVisitsTable> {
  $$CachedVisitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localId =>
      $composableBuilder(column: $table.localId, builder: (column) => column);

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get clientId =>
      $composableBuilder(column: $table.clientId, builder: (column) => column);

  GeneratedColumn<String> get childServerId => $composableBuilder(
    column: $table.childServerId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get childClientId => $composableBuilder(
    column: $table.childClientId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get childMedicalRecordId => $composableBuilder(
    column: $table.childMedicalRecordId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get facilityId => $composableBuilder(
    column: $table.facilityId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get visitDate =>
      $composableBuilder(column: $table.visitDate, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get rawJson =>
      $composableBuilder(column: $table.rawJson, builder: (column) => column);
}

class $$CachedVisitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedVisitsTable,
          CachedVisit,
          $$CachedVisitsTableFilterComposer,
          $$CachedVisitsTableOrderingComposer,
          $$CachedVisitsTableAnnotationComposer,
          $$CachedVisitsTableCreateCompanionBuilder,
          $$CachedVisitsTableUpdateCompanionBuilder,
          (
            CachedVisit,
            BaseReferences<_$AppDatabase, $CachedVisitsTable, CachedVisit>,
          ),
          CachedVisit,
          PrefetchHooks Function()
        > {
  $$CachedVisitsTableTableManager(_$AppDatabase db, $CachedVisitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedVisitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedVisitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedVisitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localId = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> clientId = const Value.absent(),
                Value<String?> childServerId = const Value.absent(),
                Value<String?> childClientId = const Value.absent(),
                Value<String?> childMedicalRecordId = const Value.absent(),
                Value<String?> facilityId = const Value.absent(),
                Value<String?> visitDate = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                Value<String> rawJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedVisitsCompanion(
                localId: localId,
                serverId: serverId,
                clientId: clientId,
                childServerId: childServerId,
                childClientId: childClientId,
                childMedicalRecordId: childMedicalRecordId,
                facilityId: facilityId,
                visitDate: visitDate,
                status: status,
                version: version,
                rawJson: rawJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localId,
                Value<String?> serverId = const Value.absent(),
                Value<String?> clientId = const Value.absent(),
                Value<String?> childServerId = const Value.absent(),
                Value<String?> childClientId = const Value.absent(),
                Value<String?> childMedicalRecordId = const Value.absent(),
                Value<String?> facilityId = const Value.absent(),
                Value<String?> visitDate = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int> version = const Value.absent(),
                required String rawJson,
                Value<int> rowid = const Value.absent(),
              }) => CachedVisitsCompanion.insert(
                localId: localId,
                serverId: serverId,
                clientId: clientId,
                childServerId: childServerId,
                childClientId: childClientId,
                childMedicalRecordId: childMedicalRecordId,
                facilityId: facilityId,
                visitDate: visitDate,
                status: status,
                version: version,
                rawJson: rawJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedVisitsTable, CachedVisit>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedVisitsTable,
                    CachedVisit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedVisitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedVisitsTable,
      CachedVisit,
      $$CachedVisitsTableFilterComposer,
      $$CachedVisitsTableOrderingComposer,
      $$CachedVisitsTableAnnotationComposer,
      $$CachedVisitsTableCreateCompanionBuilder,
      $$CachedVisitsTableUpdateCompanionBuilder,
      (
        CachedVisit,
        BaseReferences<_$AppDatabase, $CachedVisitsTable, CachedVisit>,
      ),
      CachedVisit,
      PrefetchHooks Function()
    >;
typedef $$ReadCacheTableCreateCompanionBuilder = ReadCacheCompanion Function({
  required String cacheKey,
  required String payloadJson,
  required DateTime fetchedAt,
  Value<int> rowid,
});
typedef $$ReadCacheTableUpdateCompanionBuilder = ReadCacheCompanion Function({
  Value<String> cacheKey,
  Value<String> payloadJson,
  Value<DateTime> fetchedAt,
  Value<int> rowid,
});

class $$ReadCacheTableFilterComposer
    extends Composer<_$AppDatabase, $ReadCacheTable> {
  $$ReadCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ReadCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $ReadCacheTable> {
  $$ReadCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get cacheKey => $composableBuilder(
    column: $table.cacheKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReadCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReadCacheTable> {
  $$ReadCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get cacheKey =>
      $composableBuilder(column: $table.cacheKey, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$ReadCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReadCacheTable,
          ReadCacheData,
          $$ReadCacheTableFilterComposer,
          $$ReadCacheTableOrderingComposer,
          $$ReadCacheTableAnnotationComposer,
          $$ReadCacheTableCreateCompanionBuilder,
          $$ReadCacheTableUpdateCompanionBuilder,
          (
            ReadCacheData,
            BaseReferences<_$AppDatabase, $ReadCacheTable, ReadCacheData>,
          ),
          ReadCacheData,
          PrefetchHooks Function()
        > {
  $$ReadCacheTableTableManager(_$AppDatabase db, $ReadCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReadCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReadCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReadCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> cacheKey = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ReadCacheCompanion(
                cacheKey: cacheKey,
                payloadJson: payloadJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String cacheKey,
                required String payloadJson,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => ReadCacheCompanion.insert(
                cacheKey: cacheKey,
                payloadJson: payloadJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReadCacheTable, ReadCacheData>(table),
                  BaseReferences<_$AppDatabase, $ReadCacheTable, ReadCacheData>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReadCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReadCacheTable,
      ReadCacheData,
      $$ReadCacheTableFilterComposer,
      $$ReadCacheTableOrderingComposer,
      $$ReadCacheTableAnnotationComposer,
      $$ReadCacheTableCreateCompanionBuilder,
      $$ReadCacheTableUpdateCompanionBuilder,
      (
        ReadCacheData,
        BaseReferences<_$AppDatabase, $ReadCacheTable, ReadCacheData>,
      ),
      ReadCacheData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SyncStatesTableTableManager get syncStates =>
      $$SyncStatesTableTableManager(_db, _db.syncStates);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$CachedVaccinesTableTableManager get cachedVaccines =>
      $$CachedVaccinesTableTableManager(_db, _db.cachedVaccines);
  $$CachedReactionTypesTableTableManager get cachedReactionTypes =>
      $$CachedReactionTypesTableTableManager(_db, _db.cachedReactionTypes);
  $$CachedWilayahTableTableManager get cachedWilayah =>
      $$CachedWilayahTableTableManager(_db, _db.cachedWilayah);
  $$CachedFacilitiesTableTableManager get cachedFacilities =>
      $$CachedFacilitiesTableTableManager(_db, _db.cachedFacilities);
  $$CachedPosyanduSchedulesTableTableManager get cachedPosyanduSchedules =>
      $$CachedPosyanduSchedulesTableTableManager(
        _db,
        _db.cachedPosyanduSchedules,
      );
  $$CachedChildrenTableTableManager get cachedChildren =>
      $$CachedChildrenTableTableManager(_db, _db.cachedChildren);
  $$CachedVisitsTableTableManager get cachedVisits =>
      $$CachedVisitsTableTableManager(_db, _db.cachedVisits);
  $$ReadCacheTableTableManager get readCache =>
      $$ReadCacheTableTableManager(_db, _db.readCache);
}
