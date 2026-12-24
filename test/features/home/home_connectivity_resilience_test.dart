import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/core/connectivity/connectivity_provider.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/sync/sync_engine.dart';
import 'package:aldol/core/sync/sync_state.dart';
import 'package:aldol/features/home/data/models/dashboard_summary.dart';
import 'package:aldol/features/home/presentation/home_page.dart';
import 'package:aldol/features/home/presentation/providers/dashboard_providers.dart';
import 'package:aldol/features/home/presentation/widgets/home_connectivity_card.dart';
import 'package:aldol/shared/models/posyandu_schedule.dart';
import 'package:aldol/shared/models/user.dart';

import '../../helpers/forui_test_wrapper.dart';

class _FixedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
    CurrentUser(
      id: 'u1',
      name: 'Bidan Test',
      email: 'bidan@aldol.local',
      role: UserRole.staff,
      status: UserStatus.active,
    ),
  );
}

class _FixedConnectivityNotifier extends ConnectivityNotifier {
  _FixedConnectivityNotifier(this._initial);
  final ConnectivityState _initial;

  @override
  ConnectivityState build() => _initial;
}

class _FixedSyncEngine extends SyncEngine {
  _FixedSyncEngine(this._initial);
  final SyncEngineState _initial;

  @override
  SyncEngineState build() => _initial;

  @override
  Future<void> syncNow({bool bypassBackoff = false}) async {}
}

class _ErrorDashboardNotifier extends DashboardNotifier {
  @override
  Future<DashboardSummary> build() async => throw const AppException(
    'Available when online',
    code: AppErrorCode.networkError,
  );
}

class _EmptySchedulesNotifier extends DashboardUpcomingSchedulesNotifier {
  @override
  Future<List<PosyanduScheduleListItem>> build() async => const [];
}

class _FakeDashboardNotifier extends DashboardNotifier {
  @override
  Future<DashboardSummary> build() async => const DashboardSummary(
    totalChildren: 120,
    recentChildren: [],
    overdueCount: 5,
    topOverdueChildren: [],
    assignedFacilityCount: 2,
    assignedFacilities: [],
  );
}

void main() {
  testWidgets(
    'HomeConnectivityCard remains visible when dashboard roster fails',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_FixedSessionNotifier.new),
            connectivityProvider.overrideWith(
              () => _FixedConnectivityNotifier(
                const ConnectivityState(
                  isDeviceOnline: true,
                  isManualOffline: true,
                ),
              ),
            ),
            syncEngineProvider.overrideWith(
              () => _FixedSyncEngine(const SyncEngineState()),
            ),
            dashboardProvider.overrideWith(_ErrorDashboardNotifier.new),
            dashboardUpcomingSchedulesProvider.overrideWith(
              _EmptySchedulesNotifier.new,
            ),
          ],
          child: const ForuiTestWrapper(child: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('home_connectivity_card')), findsOneWidget);
      expect(find.byKey(const Key('work_offline_toggle')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_retry_button')), findsOneWidget);
    },
  );

  testWidgets(
    'HomeConnectivityCard never reports All changes synced when work is pending or errored',
    (tester) async {
      Widget buildWith(SyncEngineState syncState) => ProviderScope(
        key: ObjectKey(syncState),
        overrides: [
          sessionProvider.overrideWith(_FixedSessionNotifier.new),
          connectivityProvider.overrideWith(
            () => _FixedConnectivityNotifier(
              const ConnectivityState(
                isDeviceOnline: true,
                isManualOffline: false,
              ),
            ),
          ),
          syncEngineProvider.overrideWith(() => _FixedSyncEngine(syncState)),
        ],
        child: const ForuiTestWrapper(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: HomeConnectivityCard(),
          ),
        ),
      );

      // Pending items
      await tester.pumpWidget(
        buildWith(const SyncEngineState(pendingCount: 3)),
      );
      await tester.pumpAndSettle();
      expect(find.text('All changes synced'), findsNothing);
      expect(find.text('3 changes waiting to sync'), findsOneWidget);

      // Conflicts
      await tester.pumpWidget(
        buildWith(const SyncEngineState(conflictCount: 2)),
      );
      await tester.pumpAndSettle();
      expect(find.text('All changes synced'), findsNothing);
      expect(find.text('2 conflicts require review'), findsOneWidget);

      // Paused auth
      await tester.pumpWidget(
        buildWith(const SyncEngineState(status: SyncStatus.pausedAuthRequired)),
      );
      await tester.pumpAndSettle();
      expect(find.text('All changes synced'), findsNothing);
      expect(
        find.text('Sync paused — sign in again to continue.'),
        findsOneWidget,
      );

      // Sync error
      await tester.pumpWidget(
        buildWith(const SyncEngineState(status: SyncStatus.error)),
      );
      await tester.pumpAndSettle();
      expect(find.text('All changes synced'), findsNothing);
      expect(find.text('Sync failed. Please try again.'), findsOneWidget);
    },
  );

  testWidgets(
    'HomePage KPI cards keep readable non-zero width on narrow sidebar content area (344px)',
    (tester) async {
      // Simulate 600px window minus 256px sidebar = 344px remaining content area.
      tester.view.physicalSize = const Size(600, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_FixedSessionNotifier.new),
            connectivityProvider.overrideWith(
              () => _FixedConnectivityNotifier(
                const ConnectivityState(
                  isDeviceOnline: true,
                  isManualOffline: false,
                ),
              ),
            ),
            syncEngineProvider.overrideWith(
              () => _FixedSyncEngine(const SyncEngineState()),
            ),
            dashboardProvider.overrideWith(_FakeDashboardNotifier.new),
            dashboardUpcomingSchedulesProvider.overrideWith(
              _EmptySchedulesNotifier.new,
            ),
          ],
          child: const ForuiTestWrapper(
            child: SizedBox(width: 344, child: HomePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      for (final key in [
        'kpi_total_children',
        'kpi_overdue_children',
        'kpi_assigned_facilities',
      ]) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(
          size.width,
          greaterThanOrEqualTo(140),
          reason: '$key was too narrow',
        );
      }
    },
  );

  testWidgets('HomePage bento tiles lay out in a 2x2 grid on compact mobile', (
    tester,
  ) async {
    for (final width in [400.0, 599.0]) {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('mobile_kpi_$width'),
          overrides: [
            sessionProvider.overrideWith(_FixedSessionNotifier.new),
            connectivityProvider.overrideWith(
              () => _FixedConnectivityNotifier(
                const ConnectivityState(
                  isDeviceOnline: true,
                  isManualOffline: false,
                ),
              ),
            ),
            syncEngineProvider.overrideWith(
              () => _FixedSyncEngine(const SyncEngineState()),
            ),
            dashboardProvider.overrideWith(_FakeDashboardNotifier.new),
            dashboardUpcomingSchedulesProvider.overrideWith(
              _EmptySchedulesNotifier.new,
            ),
          ],
          child: const ForuiTestWrapper(child: HomePage()),
        ),
      );
      await tester.pumpAndSettle();

      final scanRect = tester.getRect(
        find.byKey(const Key('quick_action_scan')),
      );
      final totalRect = tester.getRect(
        find.byKey(const Key('kpi_total_children')),
      );
      final overdueRect = tester.getRect(
        find.byKey(const Key('kpi_overdue_children')),
      );
      final facilitiesRect = tester.getRect(
        find.byKey(const Key('kpi_assigned_facilities')),
      );

      expect(scanRect.width, totalRect.width);
      expect(overdueRect.width, facilitiesRect.width);
      expect(scanRect.top, totalRect.top);
      expect(overdueRect.top, facilitiesRect.top);
      expect(totalRect.left, greaterThan(scanRect.right));
      expect(facilitiesRect.left, greaterThan(overdueRect.right));
      expect(overdueRect.top, greaterThan(scanRect.bottom));
    }
  });
}
