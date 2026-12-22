import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/repositories/posyandu_schedules_repository.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/models/paginated_children.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/repositories/children_repository.dart';
import '../../../../shared/repositories/overdue_repository.dart';
import '../../data/models/dashboard_summary.dart';

/// AsyncNotifier that aggregates the field dashboard summary.
///
/// Implements ADR 0002 client-side dashboard composition:
/// - Aggregates Total Children and recent 5 children from `GET /api/v1/children?page=1&pageSize=5`.
/// - Aggregates Overdue count and top 5 overdue items from `GET /api/v1/immunizations/overdue?page=1&pageSize=5`.
/// - Aggregates assigned facility counts and facility details from the authenticated user profile (`CurrentUser.facilities`).
/// - Refreshes automatically when clinical mutations occur via [clinicalEpochProvider].
/// - Strictly conforms to feature-first architectural rules by importing ONLY `shared/` and `core/`.
class DashboardNotifier extends AsyncNotifier<DashboardSummary> {
  @override
  Future<DashboardSummary> build() async {
    final session = ref.watch(sessionProvider);
    if (session is! SessionAuthenticated) {
      throw const AppException(
        'User must be authenticated to access dashboard data',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    // Auto-refresh when clinical events (vaccinations, registrations, etc.) occur
    ref.watch(clinicalEpochProvider);
    // Re-fetch automatically when returning online after a manual-offline cache miss.
    ref.listen<bool>(
      connectivityProvider.select((c) => c.isEffectivelyOnline),
      (prev, isOnline) {
        if (isOnline && prev == false && state.hasError) {
          ref.invalidateSelf();
        }
      },
    );
    final childrenRepo = ref.watch(childrenRepositoryProvider);
    final overdueRepo = ref.watch(overdueRepositoryProvider);

    // Fetch children and overdue rosters concurrently
    final childrenFuture = childrenRepo.getChildren(page: 1, pageSize: 5);
    final overdueFuture = overdueRepo.getOverdue(page: 1, pageSize: 5);

    final results = await Future.wait([childrenFuture, overdueFuture]);
    final childrenResponse = results[0] as PaginatedChildren;
    final overdueResponse = results[1] as OverdueListResponse;

    final currentUser = session.user;
    final facilities = currentUser.facilities;

    return DashboardSummary(
      totalChildren: childrenResponse.total,
      recentChildren: childrenResponse.items,
      overdueCount: overdueResponse.total,
      topOverdueChildren: overdueResponse.items,
      assignedFacilityCount: facilities.length,
      assignedFacilities: facilities,
    );
  }

  /// Refreshes the dashboard data.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Errors during refresh are captured in AsyncNotifier.state
      // and surfaced via AsyncValue.error to the UI without terminating the app.
    }
  }
}

/// Provider exposing the composite field dashboard summary.
/// Auto-retry disabled per Riverpod 3 standards (`retry: (retryCount, error) => null`).
final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardSummary>(
      DashboardNotifier.new,
      retry: (retryCount, error) => null,
    );

/// AsyncNotifier providing active and upcoming Posyandu schedules for the dashboard calendar.
///
/// Concurrently fetches `status=TODAY` and `status=UPCOMING` (page=1, pageSize=50),
/// scopes `mySchedules=true` for STAFF and `mySchedules=false` for ADMIN,
/// deduplicates by schedule ID, orders TODAY sessions ahead of UPCOMING sessions,
/// and invalidates on clinical mutations via [clinicalEpochProvider].
/// Per-day filtering happens client-side in the Home calendar preview widget.
class DashboardUpcomingSchedulesNotifier
    extends AsyncNotifier<List<PosyanduScheduleListItem>> {
  @override
  Future<List<PosyanduScheduleListItem>> build() async {
    final session = ref.watch(sessionProvider);
    if (session is! SessionAuthenticated) {
      throw const AppException(
        'User must be authenticated to access schedules preview',
        code: AppErrorCode.unauthorized,
        statusCode: 401,
      );
    }

    // Auto-refresh when clinical mutations occur
    ref.watch(clinicalEpochProvider);
    // Re-fetch automatically when returning online after a manual-offline cache miss.
    ref.listen<bool>(
      connectivityProvider.select((c) => c.isEffectivelyOnline),
      (prev, isOnline) {
        if (isOnline && prev == false && state.hasError) {
          ref.invalidateSelf();
        }
      },
    );

    final userRole = session.user.role;
    final mySchedules = userRole == UserRole.staff;

    final schedulesRepo = ref.watch(posyanduSchedulesRepositoryProvider);

    final todayFuture = schedulesRepo.getSchedules(
      page: 1,
      pageSize: 50,
      status: PosyanduScheduleQueryStatus.today,
      mySchedules: mySchedules,
    );
    final upcomingFuture = schedulesRepo.getSchedules(
      page: 1,
      pageSize: 50,
      status: PosyanduScheduleQueryStatus.upcoming,
      mySchedules: mySchedules,
    );

    final results = await Future.wait([todayFuture, upcomingFuture]);
    final todayList = results[0].items;
    final upcomingList = results[1].items;

    final seenIds = <String>{};
    final combined = <PosyanduScheduleListItem>[];

    for (final item in [...todayList, ...upcomingList]) {
      if (seenIds.add(item.id)) {
        combined.add(item);
      }
    }
    return combined;
  }

  /// Refreshes the upcoming schedules preview data.
  Future<void> refresh() async {
    ref.invalidateSelf();
    try {
      await future;
    } catch (_) {
      // Captures error in state for AsyncValue.error display
    }
  }
}

/// Dedicated provider for the Home Dashboard upcoming Posyandu schedules preview.
/// Auto-retry disabled per Riverpod 3 standards (`retry: (retryCount, error) => null`).
final dashboardUpcomingSchedulesProvider =
    AsyncNotifierProvider<
      DashboardUpcomingSchedulesNotifier,
      List<PosyanduScheduleListItem>
    >(
      DashboardUpcomingSchedulesNotifier.new,
      retry: (retryCount, error) => null,
    );
