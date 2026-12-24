import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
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

/// Batch-reads and decodes payloads for [cacheKeys] from `read_cache`.
///
/// Chunks queries at 500 keys to stay below SQLite's bind-parameter limit.
Future<Map<String, Map<String, dynamic>>> lookupReadCacheBatch(
  AppDatabase db, {
  required Iterable<String> cacheKeys,
}) async {
  final uniqueKeys = cacheKeys.toSet().toList();
  if (uniqueKeys.isEmpty) return const {};

  const chunkSize = 500;
  final result = <String, Map<String, dynamic>>{};
  for (var i = 0; i < uniqueKeys.length; i += chunkSize) {
    final end = (i + chunkSize).clamp(0, uniqueKeys.length);
    final chunk = uniqueKeys.sublist(i, end);
    final rows = await (db.select(
      db.readCache,
    )..where((t) => t.cacheKey.isIn(chunk))).get();
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row.payloadJson);
        if (decoded is Map<String, dynamic>) {
          result[row.cacheKey] = decoded;
        }
      } catch (_) {}
    }
  }
  return result;
}

/// Default retention window for derived `read_cache` entries (1 monthly cycle).
const Duration defaultReadCacheTtl = Duration(days: 30);

/// Deletes `read_cache` rows older than [maxAge] relative to [now].
///
/// Returns the number of deleted rows.
Future<int> pruneExpiredReadCache(
  AppDatabase db, {
  Duration maxAge = defaultReadCacheTtl,
  DateTime? now,
}) {
  final cutoff = (now ?? DateTime.now()).toUtc().subtract(maxAge);
  return (db.delete(
    db.readCache,
  )..where((t) => t.fetchedAt.isSmallerThanValue(cutoff))).go();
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
