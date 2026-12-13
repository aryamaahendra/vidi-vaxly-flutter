import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/connectivity/connectivity_provider.dart';
import 'package:my_app/core/connectivity/connectivity_source.dart';

class FakeConnectivitySource implements ConnectivitySource {
  FakeConnectivitySource({bool initialConnected = true})
    : _connected = initialConnected;

  bool _connected;
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> isConnected() async => _connected;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  void emit(bool connected) {
    _connected = connected;
    _controller.add(connected);
  }

  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() {
  group('ConnectivityNotifier', () {
    test('transitions deterministically between online, offlineAuto, and offlineManual', () async {
      final fakeSource = FakeConnectivitySource(initialConnected: true);
      final container = ProviderContainer(
        overrides: [connectivitySourceProvider.overrideWithValue(fakeSource)],
      );
      addTearDown(() async {
        container.dispose();
        await fakeSource.dispose();
      });

      // Allow initial async check to settle.
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.online,
      );
      expect(container.read(connectivityProvider).isEffectivelyOnline, isTrue);

      // Device loses signal -> offlineAuto.
      fakeSource.emit(false);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.offlineAuto,
      );
      expect(container.read(connectivityProvider).isEffectivelyOnline, isFalse);

      // Device regains signal -> online.
      fakeSource.emit(true);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.online,
      );

      // Staff toggles "Work Offline" -> offlineManual (overrides device online).
      container.read(connectivityProvider.notifier).toggleManualOffline();
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.offlineManual,
      );
      expect(container.read(connectivityProvider).isEffectivelyOnline, isFalse);

      // Even if device signal drops and returns, offlineManual stays active.
      fakeSource.emit(false);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.offlineManual,
      );

      fakeSource.emit(true);
      await Future<void>.delayed(Duration.zero);
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.offlineManual,
      );

      // Staff toggles "Work Offline" off -> online.
      container.read(connectivityProvider.notifier).toggleManualOffline();
      expect(
        container.read(connectivityProvider).mode,
        ConnectivityMode.online,
      );
    });
  });
}
