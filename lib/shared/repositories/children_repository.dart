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
import '../../core/utils/uuid_utils.dart';
import '../models/child_detail.dart';
import '../models/child_guardian.dart';
import '../models/child_registration_result.dart';
import '../models/child_update_result.dart';
import '../models/clinical_triage.dart';
import '../models/create_child_request.dart';
import '../models/immunization_status.dart';
import '../models/paginated_children.dart';
import '../models/update_child_request.dart';
import 'children_local_store.dart';
import 'mocks/mock_children_repository.dart';
export 'mocks/mock_children_repository.dart';

/// Repository handling Child registry, KMS card SVGs, and Triage lookup.
class ChildrenRepository {
  ChildrenRepository({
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
  ChildrenLocalStore? get _local =>
      _db != null ? ChildrenLocalStore(_db) : null;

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

  /// Lists paginated children with optional search and filters.
  ///
  /// Calls `GET /api/v1/children`.
  Future<PaginatedChildren> getChildren({
    int page = 1,
    int pageSize = 15,
    String? search,
    ChildSex? sex,
    String? facilityId,
    String? wilayahId,
    String? guardianProfileId,
    ChildOverallStatus? immunizationStatus,
  }) async {
    final local = _local;
    if (!_online && local != null) {
      _onServingCached?.call(true);
      return local.getChildren(
        page: page,
        pageSize: pageSize,
        search: search,
        sex: sex,
        facilityId: facilityId,
        wilayahId: wilayahId,
        guardianProfileId: guardianProfileId,
        immunizationStatus: immunizationStatus,
      );
    }
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (sex != null) 'sex': sex.toWire(),
        if (facilityId != null && facilityId.trim().isNotEmpty)
          'facilityId': facilityId.trim(),
        if (wilayahId != null && wilayahId.trim().isNotEmpty)
          'wilayahId': wilayahId.trim(),
        if (guardianProfileId != null && guardianProfileId.trim().isNotEmpty)
          'guardianProfileId': guardianProfileId.trim(),
        if (immunizationStatus != null)
          'immunizationStatus': immunizationStatus.toWire(),
      };

      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childrenEndpoint,
        queryParameters: queryParams,
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      final serverPage = PaginatedChildren.fromJson(data);
      final result = local != null
          ? await local.mergeOnlineChildren(
              serverPage,
              page: page,
              search: search,
              sex: sex,
              facilityId: facilityId,
              wilayahId: wilayahId,
              guardianProfileId: guardianProfileId,
              immunizationStatus: immunizationStatus,
            )
          : serverPage;
      _onServingCached?.call(false);
      return result;
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && local != null) {
        _onServingCached?.call(true);
        return local.getChildren(
          page: page,
          pageSize: pageSize,
          search: search,
          sex: sex,
          facilityId: facilityId,
          wilayahId: wilayahId,
          guardianProfileId: guardianProfileId,
          immunizationStatus: immunizationStatus,
        );
      }
      throw AppException.fromDio(e);
    }
  }

  /// Registers a new child and guardian(s).
  ///
  /// Calls `POST /api/v1/children` when online, or writes optimistically to
  /// Drift + Sync Outbox when offline or on pre-send connection error.
  Future<ChildRegistrationResult> createChild(
    CreateChildRequest request, {
    bool forceOutbox = false,
    String? idempotencyKey,
  }) async {
    final resolvedKey = idempotencyKey ?? UuidUtils.v4();
    if (!forceOutbox && _online) {
      try {
        final response = await _client.dio.post<Map<String, dynamic>>(
          AppConfig.childrenEndpoint,
          data: request.toJson(),
          options: Options(headers: {'Idempotency-Key': resolvedKey}),
        );

        final data = response.data;
        if (data == null) {
          throw const AppException(
            'Empty response from server',
            code: AppErrorCode.internalError,
          );
        }

        final child = ChildDetail.fromJson(data);
        await _local?.upsertChild(child);
        return ChildRegistrationSuccess(child);
      } on DioException catch (e) {
        if (e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          throw const AmbiguousWriteTimeoutException();
        }
        if (isPreSendConnectionError(e) && _local != null) {
          return _createChildOffline(request, idempotencyKey: resolvedKey);
        }
        final exception = AppException.fromDio(e);
        if (exception.code == AppErrorCode.conflict ||
            exception.statusCode == 409) {
          final guardianProfileId = exception.conflictingGuardianProfileId;
          if (guardianProfileId != null && guardianProfileId.isNotEmpty) {
            return ChildRegistrationGuardianConflict(
              guardianProfileId: guardianProfileId,
              message: exception.message,
            );
          }

          final medicalRecordId = exception.conflictingMedicalRecordId;
          if (medicalRecordId != null && medicalRecordId.isNotEmpty) {
            return ChildRegistrationDuplicateNikConflict(
              medicalRecordId: medicalRecordId,
              message: exception.message,
            );
          }
        }
        throw exception;
      }
    }

    return _createChildOffline(
      request,
      triggerSync: !forceOutbox,
      idempotencyKey: resolvedKey,
    );
  }

  Future<ChildRegistrationResult> _createChildOffline(
    CreateChildRequest request, {
    bool triggerSync = true,
    String? idempotencyKey,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline storage unavailable',
        code: AppErrorCode.networkError,
      );
    }
    final userId = requireAuthenticatedUserId(_currentUserId);
    final result = await local.createChildOffline(
      request,
      userId: userId,
      idempotencyKey: idempotencyKey,
    );
    _onOutboxEnqueued?.call(triggerSync: triggerSync);
    return result;
  }

  /// Retrieves full child details by ID (`GET /api/v1/children/{id}`).
  Future<ChildDetail> getChild(String id) async {
    final local = _local;
    var queryId = id;
    if (local != null) {
      final hasPendingOrProvisional = await local.hasPendingOutboxOrProvisional(
        id,
      );
      if (!_online || hasPendingOrProvisional) {
        _onServingCached?.call(true);
        return local.getChild(id);
      }
      final resolvedServerId = await local.resolveServerId(id);
      if (resolvedServerId != null) {
        queryId = resolvedServerId;
      }
    }
    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childDetailEndpoint(queryId),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      final child = ChildDetail.fromJson(data);
      await local?.upsertChild(child);
      _onServingCached?.call(false);
      return child;
    } on DioException catch (e) {
      if (isNetworkOrTimeoutError(e) && local != null) {
        _onServingCached?.call(true);
        return local.getChild(id);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  /// Updates child demographic and domicile details.
  ///
  /// Calls `PATCH /api/v1/children/{id}` when online with no pending outbox
  /// items, or writes optimistically to Drift + Sync Outbox.
  Future<ChildUpdateResult> updateChild(
    String id,
    UpdateChildRequest request, {
    bool forceOutbox = false,
  }) async {
    final local = _local;
    final hasPending =
        local != null && await local.hasPendingOutboxOrProvisional(id);
    if (!forceOutbox && _online && !hasPending) {
      final queryId = await local?.resolveServerId(id) ?? id;
      try {
        final response = await _client.dio.patch<Map<String, dynamic>>(
          AppConfig.childDetailEndpoint(queryId),
          data: request.toJson(),
        );

        final data = response.data;
        if (data == null) {
          throw const AppException(
            'Empty response from server',
            code: AppErrorCode.internalError,
          );
        }

        final child = ChildDetail.fromJson(data);
        await local?.upsertChild(child);
        return ChildUpdateResult(child: child, queuedOffline: false);
      } on DioException catch (e) {
        if (e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.sendTimeout) {
          throw const AmbiguousWriteTimeoutException();
        }
        if (isPreSendConnectionError(e) && local != null) {
          final updated = await _updateChildOffline(id, request);
          return ChildUpdateResult(child: updated, queuedOffline: true);
        }
        final parsed = AppException.fromDio(
          e,
          notFoundMessage: 'Child not found',
        );
        if (parsed.code == AppErrorCode.forbidden ||
            parsed.statusCode == 403 ||
            parsed.rawCode == 'FORBIDDEN') {
          throw const AppException(
            "You can only edit children registered in your facility's Wilayah or who have visited your facility. Record a visit first or ask an Admin.",
            code: AppErrorCode.forbidden,
            statusCode: 403,
            rawCode: 'FORBIDDEN',
          );
        }
        throw parsed;
      }
    }

    final updated = await _updateChildOffline(
      id,
      request,
      triggerSync: !forceOutbox,
    );
    return ChildUpdateResult(child: updated, queuedOffline: true);
  }

  Future<ChildDetail> _updateChildOffline(
    String id,
    UpdateChildRequest request, {
    bool triggerSync = true,
  }) async {
    final local = _local;
    if (local == null) {
      throw const AppException(
        'Offline storage unavailable',
        code: AppErrorCode.networkError,
      );
    }
    final userId = requireAuthenticatedUserId(_currentUserId);
    final updated = await local.updateChildOffline(id, request, userId: userId);
    _onOutboxEnqueued?.call(triggerSync: triggerSync);
    return updated;
  }

  /// Fetches the Code 128 barcode SVG string for the child's KMS card.
  Future<String> getCardBarcodeSvg(String id) async {
    try {
      final response = await _client.dio.get<String>(
        AppConfig.childBarcodeEndpoint(id),
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'image/svg+xml'},
        ),
      );

      final data = response.data;
      if (data == null || data.trim().isEmpty) {
        throw const AppException(
          'Empty barcode SVG response from server',
          code: AppErrorCode.internalError,
        );
      }

      return data;
    } on DioException catch (e) {
      throw _parseSvgDioException(e, notFoundMessage: 'Child not found');
    }
  }

  /// Fetches the QR code SVG string for the child's KMS card.
  Future<String> getCardQrCodeSvg(String id) async {
    try {
      final response = await _client.dio.get<String>(
        AppConfig.childQrcodeEndpoint(id),
        options: Options(
          responseType: ResponseType.plain,
          headers: {'Accept': 'image/svg+xml'},
        ),
      );

      final data = response.data;
      if (data == null || data.trim().isEmpty) {
        throw const AppException(
          'Empty QR code SVG response from server',
          code: AppErrorCode.internalError,
        );
      }

      return data;
    } on DioException catch (e) {
      throw _parseSvgDioException(e, notFoundMessage: 'Child not found');
    }
  }

  /// Looks up enriched clinical triage summary by scanned Medical Record ID,
  /// distinguishing a confirmed server 404 from an offline local-cache miss.
  Future<TriageLookupOutcome> lookupTriageOutcome(
    String medicalRecordId,
  ) async {
    final normalizedId = medicalRecordId.trim().toUpperCase();
    if (normalizedId.isEmpty) {
      return const TriageOutcomeNotFound(isOfflineMiss: false);
    }

    final local = _local;
    if (!_online && local != null) {
      _onServingCached?.call(true);
      final cached = await local.lookupTriage(normalizedId);
      return cached != null
          ? TriageOutcomeFound(cached)
          : const TriageOutcomeNotFound(isOfflineMiss: true);
    }

    try {
      final response = await _client.dio.get<Map<String, dynamic>>(
        AppConfig.childLookupEndpoint(normalizedId),
      );

      final data = response.data;
      if (data == null) {
        throw const AppException(
          'Empty response from server',
          code: AppErrorCode.internalError,
        );
      }

      _onServingCached?.call(false);
      final triage = ClinicalTriage.fromJson(data);
      if (_db != null) {
        await upsertReadCache(
          _db,
          cacheKey: 'triage:$normalizedId',
          payload: data,
        );
      }
      return TriageOutcomeFound(triage);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return const TriageOutcomeNotFound(isOfflineMiss: false);
      }
      if (isNetworkOrTimeoutError(e) && local != null) {
        _onServingCached?.call(true);
        final cached = await local.lookupTriage(normalizedId);
        return cached != null
            ? TriageOutcomeFound(cached)
            : const TriageOutcomeNotFound(isOfflineMiss: true);
      }
      throw AppException.fromDio(e, notFoundMessage: 'Child not found');
    }
  }

  /// Looks up enriched clinical triage summary by scanned Medical Record ID.
  Future<ClinicalTriage?> lookupTriage(String medicalRecordId) async {
    final outcome = await lookupTriageOutcome(medicalRecordId);
    return switch (outcome) {
      TriageOutcomeFound(:final triage) => triage,
      TriageOutcomeNotFound() => null,
    };
  }

  AppException _parseSvgDioException(
    DioException e, {
    String? notFoundMessage,
  }) {
    final response = e.response;
    if (response != null && response.data is String) {
      try {
        final decoded = jsonDecode(response.data as String);
        if (decoded is Map<String, dynamic>) {
          return AppException.fromApiV1Error(
            decoded,
            statusCode: response.statusCode,
          );
        }
      } catch (_) {}
    }
    return AppException.fromDio(e, notFoundMessage: notFoundMessage);
  }
}

/// Result of [ChildrenRepository.lookupTriageOutcome], distinguishing a
/// confirmed server 404 from an offline local-cache miss.
sealed class TriageLookupOutcome {
  const TriageLookupOutcome();
}

final class TriageOutcomeFound extends TriageLookupOutcome {
  const TriageOutcomeFound(this.triage);
  final ClinicalTriage triage;
}

final class TriageOutcomeNotFound extends TriageLookupOutcome {
  const TriageOutcomeNotFound({this.isOfflineMiss = false});
  final bool isOfflineMiss;
}

/// Simulated mock implementation of [ChildrenRepository] for offline demo mode (`USE_MOCK_AUTH=true`).
final childrenRepositoryProvider = Provider<ChildrenRepository>((ref) {
  if (AppConfig.useMockAuth) {
    return MockChildrenRepository();
  }
  final apiClient = ref.watch(apiClientProvider);
  final db = ref.watch(appDatabaseProvider);
  return ChildrenRepository(
    apiClient: apiClient,
    db: db,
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
