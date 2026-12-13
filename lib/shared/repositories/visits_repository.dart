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
  final void Function()? _onOutboxEnqueued;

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
          .hasPendingOutboxForChildOrProvisional(request.childId);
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
    return _enqueueCreateVisit(request, idempotencyKey: idempotencyKey);
  }

  /// Lists clinical visit encounters for a child (`GET /api/v1/visits?childId=...`).
  Future<List<Visit>> getVisits({required String childId}) async {
    final local = _local;
    if (!_online && local != null) {
      _onServingCached?.call(true);
      return local.getVisits(childId);
    }
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitsEndpoint,
        queryParameters: {'childId': childId},
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is List<dynamic>) {
        _onServingCached?.call(false);
        return parsed
            .map((e) => Visit.fromJson(e as Map<String, dynamic>))
            .toList();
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

  /// Loads a single visit encounter by ID (`GET /api/v1/visits/{id}`).
  Future<Visit> getVisit(String id) async {
    final local = _local;
    if (!_online && local != null) {
      _onServingCached?.call(true);
      return local.getVisit(id);
    }
    try {
      final response = await _client.dio.get<dynamic>(
        AppConfig.visitDetailEndpoint(id),
      );

      final data = response.data;
      final parsed = data is String ? jsonDecode(data) : data;
      if (parsed is Map<String, dynamic>) {
        _onServingCached?.call(false);
        return Visit.fromJson(parsed);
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
    if (local != null) {
      final existing = await local.findCachedVisitRow(id);
      final hasPending = await local.hasPendingOutboxForVisit(
        id,
        childId: existing?.childServerId ?? existing?.childClientId,
      );
      final isLocalOnly = existing != null && existing.serverId == null;
      if (!_online || hasPending || isLocalOnly) {
        return _enqueueUpdateVisit(id, request, existing: existing);
      }
    }

    try {
      final response = await _client.dio.patch<dynamic>(
        AppConfig.visitDetailEndpoint(id),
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
    return _enqueueUpdateVisit(id, request, existing: existing);
  }

  /// Finalizes an UNCOMMITTED draft visit into COMMITTED via
  /// `POST /api/v1/visits/{id}/commit`, or persists locally and enqueues
  /// `commit_visit`.
  Future<Visit> commitVisit(String id) async {
    final local = _local;
    if (local != null) {
      final existing = await local.findCachedVisitRow(id);
      final hasPending = await local.hasPendingOutboxForVisit(
        id,
        childId: existing?.childServerId ?? existing?.childClientId,
      );
      final isLocalOnly = existing != null && existing.serverId == null;
      if (!_online || hasPending || isLocalOnly) {
        return _enqueueCommitVisit(id, existing: existing);
      }
    }

    try {
      final response = await _client.dio.post<dynamic>(
        AppConfig.visitCommitEndpoint(id),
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
    return _enqueueCommitVisit(id, existing: existing);
  }

  bool _isReceiveTimeoutError(DioException e) {
    return e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout;
  }

  Future<Visit> _enqueueCreateVisit(
    CreateVisitRequest request, {
    required String idempotencyKey,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }
    final visit = await local.enqueueCreateVisit(
      request,
      idempotencyKey: idempotencyKey,
      userId: _currentUserId?.call() ?? '',
    );
    _onOutboxEnqueued?.call();
    return visit;
  }

  Future<Visit> _enqueueUpdateVisit(
    String id,
    UpdateVisitRequest request, {
    CachedVisit? existing,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }
    final visit = await local.enqueueUpdateVisit(
      id,
      request,
      userId: _currentUserId?.call() ?? '',
      existing: existing,
    );
    _onOutboxEnqueued?.call();
    return visit;
  }

  Future<Visit> _enqueueCommitVisit(String id, {CachedVisit? existing}) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline database unavailable',
        code: AppErrorCode.internalError,
      );
    }
    final visit = await local.enqueueCommitVisit(
      id,
      userId: _currentUserId?.call() ?? '',
      existing: existing,
    );
    _onOutboxEnqueued?.call();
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
    onOutboxEnqueued: () {
      final engine = ref.read(syncEngineProvider.notifier);
      unawaited(engine.refreshCounts());
      if (ref.read(connectivityProvider).isEffectivelyOnline) {
        unawaited(engine.syncNow());
      }
    },
  );
});
