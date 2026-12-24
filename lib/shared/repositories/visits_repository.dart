import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/database/app_database.dart';
import '../../core/database/database_executor.dart';
import '../../core/errors/app_exception.dart';
import '../../core/network/api_client.dart';
import '../../core/sync/offline_read_helper.dart';
import '../../core/sync/sync_engine.dart';
import '../models/create_visit_request.dart';
import '../models/update_visit_request.dart';
import '../models/visit.dart';
import 'mocks/mock_visits_repository.dart';
import 'visits_local_store.dart';
export 'mocks/mock_visits_repository.dart';

/// Repository for clinical visit encounters, idempotency retry, draft lifecycle,
/// and growth measurement retrieval.
class VisitsRepository {
  VisitsRepository({
    this.apiClient,
    this._db,
    this._isEffectivelyOnline,
    this._onServingCached,
    this._currentUserId,
    this._onOutboxEnqueued,
  });

  final ApiClient? apiClient;
  final AppDatabase? _db;
  final bool Function()? _isEffectivelyOnline;
  final void Function(bool)? _onServingCached;
  final String Function()? _currentUserId;
  final void Function({bool triggerSync})? _onOutboxEnqueued;

  bool get _online => _isEffectivelyOnline?.call() ?? true;
  VisitsLocalStore? get _local => _db != null ? VisitsLocalStore(_db) : null;

  ApiClient get _client {
    final client = apiClient;
    if (client == null) {
      throw const AppException(
        'Network client unavailable',
        code: AppErrorCode.internalError,
      );
    }
    return client;
  }

  /// Submits an atomic clinical visit encounter via `POST /api/v1/visits`,
  /// or persists locally and enqueues `create_visit` when offline or when the
  /// target child has pending Sync Outbox items.
  Future<Visit> createVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    final local = _local;
    if (local != null) {
      final hasPendingOrProvisional = await local
          .hasPendingOutboxForChildOrProvisional(
            request.childId,
            childMedicalRecordId: request.childMedicalRecordId,
          );
      if (!_online || hasPendingOrProvisional) {
        return _enqueueCreateVisit(request, idempotencyKey: idempotencyKey);
      }
    }

    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitsEndpoint,
        data: request.toJson(),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        await local?.upsertVisit(visit);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isPreSendConnectionError(e) && local != null) {
        return _enqueueCreateVisit(request, idempotencyKey: idempotencyKey);
      }
      if (_isReceiveTimeoutError(e)) {
        throw const AmbiguousWriteTimeoutException();
      }
      throw AppException.fromDio(e);
    }
  }

  /// Explicitly saves a create-visit operation to the Sync Outbox.
  Future<Visit> saveCreateVisitToOutbox(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) {
    return _enqueueCreateVisit(
      request,
      idempotencyKey: idempotencyKey,
      triggerSync: false,
    );
  }

  /// Lists clinical visit encounters for a child (`GET /api/v1/visits?childId=...`).
  Future<List<Visit>> getVisits({required String childId}) async {
    final local = _local;
    var queryChildId = childId;
    if (local != null) {
      final childState = await local.resolveChildSyncState(childId);
      if (!_online || childState.isProvisional) {
        _onServingCached?.call(true);
        return local.getVisits(childId);
      }
      if (childState.serverId != null) {
        queryChildId = childState.serverId!;
      }
    }
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitsEndpoint,
        queryParameters: {'childId': queryChildId},
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is List<dynamic>) {
        final serverVisits = parsed
            .map((e) => Visit.fromJson(e as Map<String, dynamic>))
            .toList();
        final result = local != null
            ? await _writeThroughAndMergeVisits(
                local,
                childId: queryChildId,
                serverVisits: serverVisits,
              )
            : (serverVisits
                ..sort((a, b) => b.visitDate.compareTo(a.visitDate)));
        _onServingCached?.call(false);
        return result;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && local != null) {
        _onServingCached?.call(true);
        return local.getVisits(childId);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  Future<List<Visit>> _writeThroughAndMergeVisits(
    VisitsLocalStore local, {
    required String childId,
    required List<Visit> serverVisits,
  }) async {
    for (final visit in serverVisits) {
      final existing = await local.findCachedVisitRow(visit.id);
      final hasPending = await local.hasPendingOutboxForVisit(
        visit.id,
        clientId: visit.clientId ?? existing?.clientId,
        serverId: existing?.serverId,
      );
      if (!hasPending) {
        await local.upsertVisit(visit);
      }
    }

    final localVisits = await local.getVisits(childId);
    final merged = List<Visit>.from(serverVisits);
    for (final localVisit in localVisits) {
      final row = await local.findCachedVisitRow(localVisit.id);
      final isProvisional = row != null && row.serverId == null;
      final hasPending = await local.hasPendingOutboxForVisit(
        localVisit.id,
        clientId: localVisit.clientId ?? row?.clientId,
        serverId: row?.serverId,
      );
      if (!isProvisional && !hasPending) continue;

      final matchIndex = merged.indexWhere(
        (sv) =>
            sv.id == localVisit.id ||
            (localVisit.clientId != null &&
                (sv.clientId == localVisit.clientId ||
                    sv.id == localVisit.clientId)) ||
            (sv.clientId != null && sv.clientId == localVisit.id),
      );
      if (matchIndex >= 0) {
        merged[matchIndex] = localVisit;
      } else {
        merged.add(localVisit);
      }
    }
    merged.sort((a, b) => b.visitDate.compareTo(a.visitDate));
    return merged;
  }

  /// Loads a single visit encounter by ID (`GET /api/v1/visits/{id}`).
  Future<Visit> getVisit(String id) async {
    final local = _local;
    var queryId = id;
    if (local != null) {
      final existing = await local.findCachedVisitRow(id);
      final isProvisional = existing != null && existing.serverId == null;
      final hasPending = await local.hasPendingOutboxForVisit(
        id,
        clientId: existing?.clientId,
        serverId: existing?.serverId,
      );
      if (!_online || isProvisional || hasPending) {
        _onServingCached?.call(true);
        return local.getVisit(id);
      }
      if (existing?.serverId != null) {
        queryId = existing!.serverId!;
      }
    }
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitDetailEndpoint(queryId),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        if (local != null) {
          final existing = await local.findCachedVisitRow(visit.id);
          final hasPending = await local.hasPendingOutboxForVisit(
            visit.id,
            clientId: visit.clientId ?? existing?.clientId,
            serverId: existing?.serverId,
          );
          if (!hasPending) {
            await local.upsertVisit(visit);
          }
        }
        _onServingCached?.call(false);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && local != null) {
        _onServingCached?.call(true);
        return local.getVisit(id);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Updates an UNCOMMITTED draft visit encounter via `PATCH /api/v1/visits/{id}`,
  /// or persists locally and enqueues `update_visit`.
  Future<Visit> updateVisit(String id, UpdateVisitRequest request) async {
    final local = _local;
    var queryId = id;
    if (local != null) {
      final existing = await local.findCachedVisitRow(id);
      final hasPending = await local.hasPendingOutboxForVisit(
        id,
        clientId: existing?.clientId,
        serverId: existing?.serverId,
        childId: existing?.childServerId ?? existing?.childClientId,
      );
      final isLocalOnly = existing != null && existing.serverId == null;
      if (!_online || hasPending || isLocalOnly) {
        return _enqueueUpdateVisit(id, request, existing: existing);
      }
      if (existing?.serverId != null) {
        queryId = existing!.serverId!;
      }
    }

    try {
      final response = await _client.dio.patch<dynamic>(
        AppConfig.visitDetailEndpoint(queryId),
        data: request.toJson(),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        await local?.upsertVisit(visit);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isPreSendConnectionError(e) && local != null) {
        final existing = await local.findCachedVisitRow(id);
        return _enqueueUpdateVisit(id, request, existing: existing);
      }
      if (_isReceiveTimeoutError(e)) {
        throw const AmbiguousWriteTimeoutException();
      }
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Explicitly saves an update-visit operation to the Sync Outbox.
  Future<Visit> saveUpdateVisitToOutbox(
    String id,
    UpdateVisitRequest request,
  ) async {
    final existing = await _local?.findCachedVisitRow(id);
    return _enqueueUpdateVisit(
      id,
      request,
      existing: existing,
      triggerSync: false,
    );
  }

  /// Finalizes an UNCOMMITTED draft visit into COMMITTED via
  /// `POST /api/v1/visits/{id}/commit`, or persists locally and enqueues
  /// `commit_visit`.
  Future<Visit> commitVisit(String id) async {
    final local = _local;
    var queryId = id;
    if (local != null) {
      final existing = await local.findCachedVisitRow(id);
      final hasPending = await local.hasPendingOutboxForVisit(
        id,
        clientId: existing?.clientId,
        serverId: existing?.serverId,
        childId: existing?.childServerId ?? existing?.childClientId,
      );
      final isLocalOnly = existing != null && existing.serverId == null;
      if (!_online || hasPending || isLocalOnly) {
        return _enqueueCommitVisit(id, existing: existing);
      }
      if (existing?.serverId != null) {
        queryId = existing!.serverId!;
      }
    }

    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitCommitEndpoint(queryId),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        final visit = Visit.fromJson(parsed);
        await local?.upsertVisit(visit);
        return visit;
      }
      throw const AppException(
        'Unexpected response format from server',
        code: AppErrorCode.internalError,
      );
    } on DioException catch (e) {
      if (isPreSendConnectionError(e) && local != null) {
        final existing = await local.findCachedVisitRow(id);
        return _enqueueCommitVisit(id, existing: existing);
      }
      if (_isReceiveTimeoutError(e)) {
        throw const AmbiguousWriteTimeoutException();
      }
      throw AppException.fromDio(e, notFoundMessage: 'Visit not found');
    }
  }

  /// Explicitly saves a commit-visit operation to the Sync Outbox.
  Future<Visit> saveCommitVisitToOutbox(String id) async {
    final existing = await _local?.findCachedVisitRow(id);
    return _enqueueCommitVisit(id, existing: existing, triggerSync: false);
  }

  bool _isReceiveTimeoutError(DioException e) {
    return e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout;
  }

  String _requireAuthenticatedUserId() {
    final userId = _currentUserId?.call() ?? '';
    if (userId.isEmpty) {
      throw const AppException(
        'Authentication required',
        code: AppErrorCode.unauthorized,
      );
    }
    return userId;
  }

  Future<Visit> _enqueueCreateVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
    bool triggerSync = true,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }
    final userId = _requireAuthenticatedUserId();
    final visit = await local.enqueueCreateVisit(
      request,
      idempotencyKey: idempotencyKey,
      userId: userId,
    );
    _onOutboxEnqueued?.call(triggerSync: triggerSync);
    return visit;
  }

  Future<Visit> _enqueueUpdateVisit(
    String id,
    UpdateVisitRequest request, {
    CachedVisit? existing,
    bool triggerSync = true,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }
    final userId = _requireAuthenticatedUserId();
    final visit = await local.enqueueUpdateVisit(
      id,
      request,
      userId: userId,
      existing: existing,
    );
    _onOutboxEnqueued?.call(triggerSync: triggerSync);
    return visit;
  }

  Future<Visit> _enqueueCommitVisit(
    String id, {
    CachedVisit? existing,
    bool triggerSync = true,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }
    final userId = _requireAuthenticatedUserId();
    final visit = await local.enqueueCommitVisit(
      id,
      userId: userId,
      existing: existing,
    );
    _onOutboxEnqueued?.call(triggerSync: triggerSync);
    return visit;
  }
}

/// Simulated mock implementation of [VisitsRepository] for offline / mock auth mode.
final visitsRepositoryProvider = Provider<VisitsRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockVisitsRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  return VisitsRepository(
    apiClient: apiClient,
    db: ref.watch(appDatabaseProvider),
    isEffectivelyOnline: () =>
        ref.read(connectivityProvider).isEffectivelyOnline,
    onServingCached: (v) =>
        ref.read(servingCachedDataProvider.notifier).setServingCached(v),
    currentUserId: () {
      final session = ref.read(sessionProvider);
      return session is SessionAuthenticated ? session.user.id : '';
    },
    onOutboxEnqueued: ({bool triggerSync = true}) {
      final engine = ref.read(syncEngineProvider.notifier);
      unawaited(engine.refreshCounts());
      if (triggerSync && ref.read(connectivityProvider).isEffectivelyOnline) {
        unawaited(engine.syncNow());
      }
    },
  );
});
