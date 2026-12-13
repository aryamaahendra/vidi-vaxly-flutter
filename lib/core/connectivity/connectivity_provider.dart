import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'connectivity_source.dart';

/// Effective connectivity mode combining device network state and Staff's
/// manual "Work Offline" override.
enum ConnectivityMode {
  /// Device has connectivity and manual offline mode is off.
  online,

  /// Device has no connectivity (automatic offline fallback).
  offlineAuto,

  /// Staff manually toggled "Work Offline" on.
  offlineManual,
}

/// Immutable state exposed by [ConnectivityNotifier].
class ConnectivityState {
  const ConnectivityState({
    required this.isDeviceOnline,
    required this.isManualOffline,
  });

  final bool isDeviceOnline;
  final bool isManualOffline;

  /// Effective connectivity mode derived deterministically from
  /// [isManualOffline] and [isDeviceOnline].
  ConnectivityMode get mode {
    if (isManualOffline) {
      return ConnectivityMode.offlineManual;
    }
    return isDeviceOnline
        ? ConnectivityMode.online
        : ConnectivityMode.offlineAuto;
  }

  /// Whether network requests should be attempted.
  bool get isEffectivelyOnline => mode == ConnectivityMode.online;

  ConnectivityState copyWith({bool? isDeviceOnline, bool? isManualOffline}) {
    return ConnectivityState(
      isDeviceOnline: isDeviceOnline ?? this.isDeviceOnline,
      isManualOffline: isManualOffline ?? this.isManualOffline,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConnectivityState &&
          runtimeType == other.runtimeType &&
          isDeviceOnline == other.isDeviceOnline &&
          isManualOffline == other.isManualOffline;

  @override
  int get hashCode => Object.hash(isDeviceOnline, isManualOffline);
}

/// Manages hybrid connectivity state (`online`, `offlineAuto`, `offlineManual`).
class ConnectivityNotifier extends Notifier<ConnectivityState> {
  StreamSubscription<bool>? _subscription;

  @override
  ConnectivityState build() {
    final source = ref.watch(connectivitySourceProvider);

    _subscription?.cancel();
    _subscription = source.onConnectivityChanged.listen((connected) {
      state = state.copyWith(isDeviceOnline: connected);
    });
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    // Check initial connectivity asynchronously without blocking build().
    unawaited(_syncInitialConnectivity(source));

    return const ConnectivityState(
      isDeviceOnline: true,
      isManualOffline: false,
    );
  }

  Future<void> _syncInitialConnectivity(ConnectivitySource source) async {
    try {
      final connected = await source.isConnected();
      if (!ref.mounted) return;
      if (state.isDeviceOnline != connected) {
        state = state.copyWith(isDeviceOnline: connected);
      }
    } catch (_) {
      // Keep current state if platform check fails.
    }
  }

  /// Sets manual "Work Offline" mode on or off.
  void setManualOffline(bool offline) {
    if (state.isManualOffline == offline) return;
    state = state.copyWith(isManualOffline: offline);
  }

  /// Toggles manual "Work Offline" mode.
  void toggleManualOffline() {
    setManualOffline(!state.isManualOffline);
  }
}

/// Riverpod provider for [ConnectivityNotifier].
final connectivityProvider =
    NotifierProvider<ConnectivityNotifier, ConnectivityState>(
      ConnectivityNotifier.new,
    );
