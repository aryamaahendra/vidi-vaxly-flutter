import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/app/shell/connectivity_status_indicator.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/auth/session_provider.dart';
import 'package:my_app/core/connectivity/connectivity_source.dart';
import 'package:my_app/core/sync/offline_read_helper.dart';
import 'package:my_app/shared/models/user.dart';

class _FakeConnectivitySource implements ConnectivitySource {
  _FakeConnectivitySource({bool initialConnected = true})
    : _connected = initialConnected;

  final bool _connected;
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> isConnected() async => _connected;

  @override
  Stream<bool> get onConnectivityChanged => _controller.stream;

  Future<void> dispose() async {
    await _controller.close();
  }
}

Widget _buildTestHarness({
  required double width,
  required bool compact,
  required ConnectivitySource source,
}) {
  return ProviderScope(
    overrides: [connectivitySourceProvider.overrideWithValue(source)],
    child: FTheme(
      data: AppTheme.buildForui(ColorThemeId.values.first),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(size: Size(width, 800)),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: compact ? width : 260,
              child: ConnectivityStatusIndicator(compact: compact),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('ConnectivityStatusIndicator', () {
    for (final width in const [400.0, 700.0, 1000.0, 1400.0]) {
      testWidgets(
        'renders and toggles Work Offline without overflow at ${width.toInt()}px',
        (tester) async {
          final fakeSource = _FakeConnectivitySource(initialConnected: true);
          addTearDown(fakeSource.dispose);

          await tester.binding.setSurfaceSize(Size(width, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final compact = width < 600;
          await tester.pumpWidget(
            _buildTestHarness(
              width: width,
              compact: compact,
              source: fakeSource,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Online'), findsOneWidget);
          expect(find.text('Work Offline'), findsOneWidget);

          await tester.tap(find.byKey(const Key('work_offline_toggle')));
          await tester.pumpAndSettle();

          expect(find.text('Offline Mode'), findsOneWidget);
          expect(find.text('Go Online'), findsOneWidget);

          await tester.tap(find.byKey(const Key('work_offline_toggle')));
          await tester.pumpAndSettle();

          expect(find.text('Online'), findsOneWidget);
          expect(find.text('Work Offline'), findsOneWidget);
          expect(find.byKey(const Key('sync_queue_button')), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('shows Offline Session and Viewing cached data indicators', (
      tester,
    ) async {
      final fakeSource = _FakeConnectivitySource(initialConnected: false);
      addTearDown(fakeSource.dispose);

      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectivitySourceProvider.overrideWithValue(fakeSource),
            sessionProvider.overrideWith(() => _StaticOfflineSessionNotifier()),
            servingCachedDataProvider.overrideWith(
              () => _StaticCachedDataNotifier(),
            ),
          ],
          child: FTheme(
            data: AppTheme.buildForui(ColorThemeId.values.first),
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: MediaQuery(
                data: MediaQueryData(size: Size(400, 800)),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 400,
                    child: ConnectivityStatusIndicator(compact: true),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Offline Session · Viewing cached data'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  });
}

class _StaticOfflineSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
    CurrentUser(
      id: 'u1',
      name: 'Kader',
      email: 'kader@example.com',
      role: UserRole.staff,
      status: UserStatus.active,
      facilities: [],
    ),
    isOfflineSession: true,
  );
}

class _StaticCachedDataNotifier extends ServingCachedDataNotifier {
  @override
  bool build() => true;
}
