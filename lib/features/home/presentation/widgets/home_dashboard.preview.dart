import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/posyandu_schedule.dart';
import 'upcoming_schedules_preview_card.dart';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/forui_wrapper.dart';
import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/models/overdue.dart';
import 'dashboard_kpi_card.dart';
import 'dashboard_quick_actions.dart';
import 'no_facilities_warning_banner.dart';
import 'recent_children_preview_card.dart';
import 'top_overdue_preview_card.dart';

Widget _dashboardPreviewWrapper(Widget child) {
  return ForuiWrapper(
    child: FScaffold(
      childPad: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: child,
          ),
        ),
      ),
    ),
  );
}

final _sampleOverdueChildren = [
  OverdueChild(
    id: 'ov_1',
    name: 'Muhammad Rizky',
    medicalRecordId: 'IMN-2024-00042',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_1',
    wilayahName: 'Kabobona',
    dateOfBirth: DateTime(2023, 6, 15),
    sex: ChildSex.male,
    daysOverdue: 25,
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'Polio 2',
        doseNumber: 2,
        dueDate: DateTime(2023, 8, 15),
      ),
      OverdueChildDose(
        vaccineName: 'DPT-HB-Hib 1',
        doseNumber: 1,
        dueDate: DateTime(2023, 8, 15),
      ),
    ],
  ),
  OverdueChild(
    id: 'ov_2',
    name: 'Siti Aminah',
    medicalRecordId: 'IMN-2024-00043',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Mawar',
    wilayahId: 'wil_1',
    wilayahName: 'Kabobona',
    dateOfBirth: DateTime(2023, 7, 20),
    sex: ChildSex.female,
    daysOverdue: 14,
    overdueDoses: [
      OverdueChildDose(
        vaccineName: 'BCG',
        doseNumber: 1,
        dueDate: DateTime(2023, 8, 20),
      ),
    ],
  ),
];

final _sampleRecentChildren = [
  ChildListItem(
    id: 'ch_1',
    name: 'Ahmad Dahlan',
    medicalRecordId: 'IMN-2024-00001',
    dateOfBirth: DateTime(2023, 1, 15),
    sex: ChildSex.male,
    wilayah: const ChildWilayahSummary(
      id: 'wil_1',
      name: 'Kabobona',
      code: '72.10.12.2011',
      level: 'DESA_KELURAHAN',
    ),
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'ch_1',
      childOverallStatus: 'up_to_date',
      seriesCompletion: SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 4,
      ),
    ),
  ),
  ChildListItem(
    id: 'ch_2',
    name: 'Fatimah Az-Zahra',
    medicalRecordId: 'IMN-2024-00002',
    dateOfBirth: DateTime(2023, 4, 10),
    sex: ChildSex.female,
    wilayah: const ChildWilayahSummary(
      id: 'wil_2',
      name: 'Kotarindau',
      code: '72.10.12.2012',
      level: 'DESA_KELURAHAN',
    ),
    immunizationStatus: const ChildRosterImmunizationStatus(
      childId: 'ch_2',
      childOverallStatus: 'overdue',
      seriesCompletion: SeriesCompletion(
        isComplete: false,
        totalSeries: 5,
        completedSeries: 2,
      ),
    ),
  ),
];

@Preview(name: 'KPI Card Normal', group: 'Dashboard KPI')
Widget kpiCardNormalPreview() => _dashboardPreviewWrapper(
  const DashboardKpiCard(
    title: 'Total Children',
    value: '142',
    icon: RemixIcons.group_line,
  ),
);

@Preview(name: 'KPI Card Overdue Danger Tone', group: 'Dashboard KPI')
Widget kpiCardOverduePreview() => _dashboardPreviewWrapper(
  Builder(
    builder: (context) {
      final tokens = context.visualTokens;
      return DashboardKpiCard(
        title: 'Overdue Children',
        value: '12',
        icon: RemixIcons.alert_line,
        iconColor: tokens.crimson,
        valueColor: tokens.crimson,
        backgroundColor: tokens.coralSoft,
        borderColor: tokens.borderColor,
      );
    },
  ),
);

@Preview(name: 'No Facilities Banner', group: 'Dashboard Banners')
Widget noFacilitiesBannerPreview() =>
    _dashboardPreviewWrapper(const NoFacilitiesWarningBanner());

@Preview(name: 'Dashboard Quick Actions', group: 'Dashboard Actions')
Widget dashboardQuickActionsPreview() =>
    _dashboardPreviewWrapper(const DashboardQuickActions());

@Preview(name: 'Top Overdue Preview Loaded', group: 'Dashboard Previews')
Widget topOverdueLoadedPreview() => _dashboardPreviewWrapper(
  TopOverduePreviewCard(
    overdueChildren: _sampleOverdueChildren,
    totalOverdueCount: 2,
  ),
);

@Preview(
  name: 'Top Overdue Preview Empty Celebration',
  group: 'Dashboard Previews',
)
Widget topOverdueEmptyPreview() => _dashboardPreviewWrapper(
  const TopOverduePreviewCard(overdueChildren: [], totalOverdueCount: 0),
);

@Preview(name: 'Recent Children Preview Loaded', group: 'Dashboard Previews')
Widget recentChildrenLoadedPreview() => _dashboardPreviewWrapper(
  RecentChildrenPreviewCard(children: _sampleRecentChildren),
);

@Preview(name: 'Recent Children Preview Empty', group: 'Dashboard Previews')
Widget recentChildrenEmptyPreview() =>
    _dashboardPreviewWrapper(const RecentChildrenPreviewCard(children: []));

final _previewToday = DateTime.utc(2026, 11, 6);

final _sampleUpcomingSchedules = [
  PosyanduScheduleListItem(
    id: 'sch_prev_1',
    facilityId: 'fac_1',
    facilityName: 'Posyandu Melati',
    wilayahName: 'Desa Sukamaju',
    scheduledDate: _previewToday,
    startTime: '08:00',
    endTime: '11:00',
    status: PosyanduScheduleStatus.today,
    eligibleChildrenCount: 12,
    servedChildrenCount: 8,
    totalSuggestedDoses: 18,
    vaccineSummary: const [
      ScheduleVaccineSummary(
        vaccineId: 'vac_bcg',
        vaccineName: 'BCG',
        totalSuggestedDoses: 4,
        pendingDoses: 1,
        administeredDoses: 3,
      ),
      ScheduleVaccineSummary(
        vaccineId: 'vac_polio1',
        vaccineName: 'Polio 1',
        totalSuggestedDoses: 6,
        pendingDoses: 2,
        administeredDoses: 4,
      ),
    ],
  ),
  PosyanduScheduleListItem(
    id: 'sch_prev_2',
    facilityId: 'fac_2',
    facilityName: 'Posyandu Mawar',
    wilayahName: 'Desa Mekarjaya',
    scheduledDate: DateTime.utc(2026, 11, 10),
    startTime: '09:00',
    status: PosyanduScheduleStatus.upcoming,
    eligibleChildrenCount: 8,
    totalSuggestedDoses: 10,
  ),
];

@Preview(name: 'Upcoming Schedules Loaded', group: 'Dashboard Previews')
Widget upcomingSchedulesLoadedPreview() => _dashboardPreviewWrapper(
  UpcomingSchedulesPreviewCard(
    schedulesAsync: AsyncValue.data(_sampleUpcomingSchedules),
    today: _previewToday,
  ),
);

@Preview(name: 'Upcoming Schedules Empty', group: 'Dashboard Previews')
Widget upcomingSchedulesEmptyPreview() => _dashboardPreviewWrapper(
  UpcomingSchedulesPreviewCard(
    schedulesAsync: const AsyncValue.data([]),
    today: _previewToday,
  ),
);

@Preview(name: 'Upcoming Schedules Error', group: 'Dashboard Previews')
Widget upcomingSchedulesErrorPreview() => _dashboardPreviewWrapper(
  UpcomingSchedulesPreviewCard(
    schedulesAsync: const AsyncValue.error(
      'Network connection failed',
      StackTrace.empty,
    ),
    today: _previewToday,
  ),
);
