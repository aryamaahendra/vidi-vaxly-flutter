import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_source.dart';
import 'package:aldol/core/sync/offline_read_helper.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_state.dart';
import 'package:aldol/core/utils/date_utils.dart';
import 'package:aldol/features/home/presentation/widgets/home_connectivity_card.dart';
import 'package:aldol/l10n/app_localizations_en.dart';
import 'package:aldol/l10n/app_localizations_id.dart';
import 'package:aldol/shared/models/user.dart';

import '../../../../helpers/forui_test_wrapper.dart';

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
  required ConnectivitySource source,
  ColorThemeId themeId = ColorThemeId.sage,
  List<Override> extraOverrides = const [],
}) {
  return ForuiTestWrapper(
    colorTheme: themeId,
    overrides: [
      connectivitySourceProvider.overrideWithValue(source),
      ...extraOverrides,
    ],
    child: FScaffold(
      childPad: false,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: HomeConnectivityCard(),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('HomeConnectivityCard', () {
    for (final width in const [400.0, 700.0, 1000.0, 1400.0]) {
      testWidgets(
        'renders and toggles Work Offline without overflow at ${width.toInt()}px',
        (tester) async {
          final fakeSource = _FakeConnectivitySource(initialConnected: true);
          addTearDown(fakeSource.dispose);

          await tester.binding.setSurfaceSize(Size(width, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            _buildTestHarness(width: width, source: fakeSource),
          );
          await tester.pumpAndSettle();

          expect(
            find.byKey(const Key('home_connectivity_card')),
            findsOneWidget,
          );
          expect(find.text('Online'), findsOneWidget);
          expect(find.text('Work Offline'), findsOneWidget);
          expect(find.byKey(const Key('sync_now_button')), findsOneWidget);
          expect(find.byKey(const Key('sync_queue_button')), findsOneWidget);

          await tester.tap(find.byKey(const Key('work_offline_toggle')));
          await tester.pumpAndSettle();

          // Confirmation dialog appears before switching to Offline Mode.
          expect(find.text('Switch to Offline Mode?'), findsOneWidget);
          await tester.tap(
            find.byKey(const Key('confirm_work_offline_button')),
          );
          await tester.pumpAndSettle();

          expect(find.text('Offline Mode'), findsOneWidget);
          expect(find.text('Go Online'), findsOneWidget);

          // Going back online does not require destructive confirmation.
          await tester.tap(find.byKey(const Key('work_offline_toggle')));
          await tester.pumpAndSettle();

          expect(find.text('Online'), findsOneWidget);
          expect(find.text('Work Offline'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('cancelling Work Offline confirmation keeps Online mode', (
      tester,
    ) async {
      final fakeSource = _FakeConnectivitySource(initialConnected: true);
      addTearDown(fakeSource.dispose);

      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _buildTestHarness(width: 400, source: fakeSource),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('work_offline_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Switch to Offline Mode?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Online'), findsOneWidget);
      expect(find.text('Work Offline'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('displays conflict badge on Sync & Conflicts icon button', (
      tester,
    ) async {
      final fakeSource = _FakeConnectivitySource(initialConnected: true);
      addTearDown(fakeSource.dispose);

      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _buildTestHarness(
          width: 400,
          source: fakeSource,
          extraOverrides: [
            syncEngineProvider.overrideWith(() => _StaticConflictSyncEngine()),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('sync_conflict_badge')), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final themeId in ColorThemeId.values) {
      testWidgets(
        'renders cleanly in ${themeId.name} theme with Offline Session and cached data',
        (tester) async {
          final fakeSource = _FakeConnectivitySource(initialConnected: false);
          addTearDown(fakeSource.dispose);

          await tester.binding.setSurfaceSize(const Size(400, 800));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                connectivitySourceProvider.overrideWithValue(fakeSource),
                sessionProvider.overrideWith(
                  () => _StaticOfflineSessionNotifier(),
                ),
                servingCachedDataProvider.overrideWith(
                  () => _StaticCachedDataNotifier(),
                ),
              ],
              child: FTheme(
                data: AppTheme.buildForui(themeId),
                child: const Directionality(
                  textDirection: TextDirection.ltr,
                  child: MediaQuery(
                    data: MediaQueryData(size: Size(400, 800)),
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: 400,
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: HomeConnectivityCard(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Offline (No Signal)'), findsOneWidget);
          expect(
            find.text('Offline Session · Viewing cached data'),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }

    test('formatRelativeTimestamp formats today, same year, and prior year in local time', () {
      final en = AppLocalizationsEn();
      final id = AppLocalizationsId();
      final now = DateTime(2026, 12, 24, 15, 30);

      // Same local calendar day -> HH:mm
      expect(
        formatRelativeTimestamp(
          DateTime(2026, 12, 24, 9, 5),
          l10n: en,
          now: now,
        ),
        '09:05',
      );
      // Earlier day in same year -> D Mmm, HH:mm (localized)
      expect(
        formatRelativeTimestamp(
          DateTime(2026, 12, 23, 14, 5),
          l10n: en,
          now: now,
        ),
        '23 Dec, 14:05',
      );
      expect(
        formatRelativeTimestamp(
          DateTime(2026, 12, 23, 14, 5),
          l10n: id,
          now: now,
        ),
        '23 Des, 14:05',
      );
      // Different year -> D Mmm YYYY, HH:mm
      expect(
        formatRelativeTimestamp(
          DateTime(2025, 12, 31, 23, 59),
          l10n: en,
          now: now,
        ),
        '31 Dec 2025, 23:59',
      );
      // UTC timestamp is converted to local time before comparing/formatting.
      final utc = DateTime.utc(2026, 12, 23, 14, 5);
      final local = utc.toLocal();
      final expectedLocal = formatRelativeTimestamp(local, l10n: en, now: now);
      expect(formatRelativeTimestamp(utc, l10n: en, now: now), expectedLocal);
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

class _StaticConflictSyncEngine extends SyncEngine {
  @override
  SyncEngineState build() => const SyncEngineState(conflictCount: 3);
}
