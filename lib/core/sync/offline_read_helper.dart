import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Returns true when [e] is a network or timeout error eligible for offline fallback.
bool isNetworkOrTimeoutError(DioException e) {
  return e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError;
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
