import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../errors/app_exception.dart';
import 'sync_constants.dart';

/// Returns the non-empty authenticated user ID or throws an unauthorized
/// [AppException] to prevent enqueueing orphaned outbox records.
String requireAuthenticatedUserId(String Function()? currentUserId) {
  final userId = currentUserId?.call() ?? '';
  if (userId.isEmpty) {
    throw const AppException(
      'Authentication required',
      code: AppErrorCode.unauthorized,
    );
  }
  return userId;
}

/// Returns true when [e] is a network or timeout error eligible for offline fallback.
bool isNetworkOrTimeoutError(DioException e) {
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError) {
    return true;
  }
  return e.type == DioExceptionType.unknown &&
      e.response == null &&
      (e.error is SocketException || e.error is IOException);
}

/// Upserts a JSON-encoded payload into `read_cache` with the current timestamp.
Future<void> upsertReadCache(
  AppDatabase db, {
  required String cacheKey,
  required Map<String, dynamic> payload,
}) async {
  await db
      .into(db.readCache)
      .insertOnConflictUpdate(
        ReadCacheCompanion.insert(
          cacheKey: cacheKey,
          payloadJson: jsonEncode(payload),
          fetchedAt: DateTime.now().toUtc(),
        ),
      );
}

/// Reads and decodes a cached payload and its `fetchedAt` timestamp from `read_cache`.
Future<({Map<String, dynamic> payload, DateTime fetchedAt})?> lookupReadCache(
  AppDatabase db, {
  required String cacheKey,
}) async {
  final row = await (db.select(
    db.readCache,
  )..where((t) => t.cacheKey.equals(cacheKey))).getSingleOrNull();
  if (row == null) return null;
  final decoded = jsonDecode(row.payloadJson);
  if (decoded is! Map<String, dynamic>) return null;
  return (payload: decoded, fetchedAt: row.fetchedAt);
}

/// Returns true if any non-terminal outbox operation targets [childId]
/// (by `targetServerId`, `targetClientId`, or payload `childId`/`childClientId`).
Future<bool> hasPendingOutboxForChild(AppDatabase db, String childId) async {
  final rows = await (db.select(
    db.syncOutbox,
  )..where((t) => t.status.isIn(OutboxStatus.activeStatuses))).get();

  for (final row in rows) {
    if (row.targetServerId == childId || row.targetClientId == childId) {
      return true;
    }
    try {
      final payload = jsonDecode(row.payloadJson);
      if (payload is Map<String, dynamic>) {
        if (payload['childId'] == childId ||
            payload['childClientId'] == childId) {
          return true;
        }
      }
    } catch (_) {}
  }
  return false;
}

/// Tracks whether the most recent clinical read was served from local Drift cache.
class ServingCachedDataNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void setServingCached(bool value) {
    if (state != value) {
      state = value;
    }
  }
}

final servingCachedDataProvider =
    NotifierProvider<ServingCachedDataNotifier, bool>(
      ServingCachedDataNotifier.new,
    );

/// Tracks the `fetchedAt` timestamp of the most recent cached derived read.
class CachedDataFetchedAtNotifier extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  void setFetchedAt(DateTime? value) {
    if (state != value) {
      state = value;
    }
  }
}

final cachedDataFetchedAtProvider =
    NotifierProvider<CachedDataFetchedAtNotifier, DateTime?>(
      CachedDataFetchedAtNotifier.new,
    );
