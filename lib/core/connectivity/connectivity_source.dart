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

/// Riverpod provider for [ConnectivitySource].
final connectivitySourceProvider = Provider<ConnectivitySource>((ref) {
  return ConnectivityPlusSource();
});
