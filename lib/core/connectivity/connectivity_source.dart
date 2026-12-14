import 'dart:io' show Platform;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Thin abstraction over device network connectivity for deterministic testing.
abstract class ConnectivitySource {
  /// Returns `true` when the device has at least one active network transport.
  Future<bool> isConnected();

  /// Emits `true`/`false` whenever the device's connectivity changes.
  Stream<bool> get onConnectivityChanged;
}

/// Production [ConnectivitySource] backed by `connectivity_plus`.
class ConnectivityPlusSource implements ConnectivitySource {
  ConnectivityPlusSource({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> isConnected() async {
    final results = await _connectivity.checkConnectivity();
    return _hasConnection(results);
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map(_hasConnection);
  }

  static bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }
}

/// No-op [ConnectivitySource] used in `flutter test` when tests do not override
/// [connectivitySourceProvider], avoiding platform channel / DBus hangs.
class _TestDefaultConnectivitySource implements ConnectivitySource {
  @override
  Future<bool> isConnected() async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}

/// Riverpod provider for [ConnectivitySource].
final connectivitySourceProvider = Provider<ConnectivitySource>((ref) {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return _TestDefaultConnectivitySource();
  }
  return ConnectivityPlusSource();
});
