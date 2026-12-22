import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/posyandu_schedule.dart';
import '../../../../shared/widgets/app_choice_chip.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/schedules_providers.dart';
import '../widgets/posyandu_facility_dropdown.dart';
import '../widgets/schedule_card.dart';
import '../widgets/schedule_table_row.dart';
import '../widgets/schedules_pagination_controls.dart';

/// Paginated Posyandu Schedules list screen (`/schedules`).
class SchedulesScreen extends ConsumerStatefulWidget {
  const SchedulesScreen({super.key});

  @override
  ConsumerState<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends ConsumerState<SchedulesScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final currentSearch = ref.read(schedulesFilterProvider).search ?? '';
    _searchController = TextEditingController(text: currentSearch);
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(schedulesFilterProvider);
    final filterNotifier = ref.read(schedulesFilterProvider.notifier);
    final schedulesAsync = ref.watch(schedulesListProvider);
    final facilitiesAsync = ref.watch(posyanduFacilitiesProvider);
    final hasActiveFilters = filter.hasActiveFilters;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/home');
        }
      },
      child: FScaffold(
        childPad: false,
        header: FHeader.nested(
          title: Text(l10n.schedulesTitle),
          prefixes: [
            FHeaderAction.back(
              key: const Key('schedules_back_button'),
              onPress: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
            ),
          ],
          suffixes: [
            Semantics(
              label: l10n.commonRefresh,
              button: true,
              child: FHeaderAction(
                key: const Key('schedules_refresh_button'),
                icon: const Icon(RemixIcons.refresh_line),
                onPress: () => ref.invalidate(schedulesListProvider),
              ),
            ),
          ],
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.only(bottom: context.floatingDockBottomPadding),
          child: ContentConstraint(
            maxWidth: 1200,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
                  child: FTextField(
                    key: const Key('schedules_search_input'),
                    control: FTextFieldControl.managed(
                      controller: _searchController,
                    ),
                    hint: l10n.schedulesSearchHint,
                    prefixBuilder: (context, style, states) => const Padding(
                      padding: EdgeInsetsDirectional.only(start: 12),
                      child: Icon(RemixIcons.search_line, size: 18),
                    ),
                    suffixBuilder: (context, style, states) =>
                        _searchController.text.isNotEmpty
                        ? Semantics(
                            label: l10n.commonClearSearch,
                            button: true,
                            child: FButton.icon(
                              key: const Key('schedules_search_clear_button'),
                              variant: FButtonVariant.ghost,
                              onPress: () {
                                _searchController.clear();
                                filterNotifier.setSearch(null);
                              },
                              child: const Icon(
                                RemixIcons.close_line,
                                size: 16,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                    onSubmit: (value) => filterNotifier.setSearch(value),
                  ),
                ),
                // Filter chips, Facility dropdown, and Clear filters
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppFilterChip(
                        key: const Key('filter_my_schedules_chip'),
                        selected: filter.mySchedules ?? false,
                        label: l10n.schedulesFilterMySchedules,
                        onSelected: (selected) =>
                            filterNotifier.setMySchedules(selected),
                      ),
                      AppChoiceChip(
                        key: const Key('filter_status_all_chip'),
                        selected:
                            filter.status == PosyanduScheduleQueryStatus.all,
                        label: PosyanduScheduleQueryStatus.all.localizedLabel(
                          l10n,
                        ),
                        onSelected: () => filterNotifier.setStatus(
                          PosyanduScheduleQueryStatus.all,
                        ),
                      ),
                      AppChoiceChip(
                        key: const Key('filter_status_today_chip'),
                        selected:
                            filter.status == PosyanduScheduleQueryStatus.today,
                        label: PosyanduScheduleQueryStatus.today.localizedLabel(
                          l10n,
                        ),
                        onSelected: () => filterNotifier.setStatus(
                          PosyanduScheduleQueryStatus.today,
                        ),
                      ),
                      AppChoiceChip(
                        key: const Key('filter_status_upcoming_chip'),
                        selected:
                            filter.status ==
                            PosyanduScheduleQueryStatus.upcoming,
                        label: PosyanduScheduleQueryStatus.upcoming
                            .localizedLabel(l10n),
                        onSelected: () => filterNotifier.setStatus(
                          PosyanduScheduleQueryStatus.upcoming,
                        ),
                      ),
                      AppChoiceChip(
                        key: const Key('filter_status_completed_chip'),
                        selected:
                            filter.status ==
                            PosyanduScheduleQueryStatus.completed,
                        label: PosyanduScheduleQueryStatus.completed
                            .localizedLabel(l10n),
                        onSelected: () => filterNotifier.setStatus(
                          PosyanduScheduleQueryStatus.completed,
                        ),
                      ),
                      PosyanduFacilityDropdown(
                        facilitiesAsync: facilitiesAsync,
                        selectedFacilityId: filter.facilityId,
                        onChanged: (val) => filterNotifier.setFacilityId(val),
                        onRetry: () =>
                            ref.invalidate(posyanduFacilitiesProvider),
                      ),
                      if (hasActiveFilters)
                        FButton(
                          key: const Key('schedules_filter_clear_all'),
                          variant: FButtonVariant.outline,
                          size: FButtonSizeVariant.sm,
                          prefix: const Icon(RemixIcons.close_line, size: 16),
                          onPress: () {
                            _searchController.clear();
                            filterNotifier.reset();
                          },
                          child: Text(l10n.commonClearFilters),
                        ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: FDivider(),
                ),
                // Body Content (Loading / Error / Empty / Data)
                schedulesAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      key: Key('schedules_loading_indicator'),
                      child: FCircularProgress(),
                    ),
                  ),
                  error: (error, _) => Padding(
                    key: const Key('schedules_error_state'),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          RemixIcons.error_warning_line,
                          size: 48,
                          color: tokens.crimson,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          localizeError(error, l10n),
                          textAlign: TextAlign.center,
                          style: typography.body.sm.copyWith(
                            color: tokens.crimson,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FButton(
                          key: const Key('schedules_retry_button'),
                          onPress: () => ref.invalidate(schedulesListProvider),
                          prefix: const Icon(RemixIcons.refresh_line, size: 18),
                          child: Text(l10n.commonRetry),
                        ),
                      ],
                    ),
                  ),
                  data: (response) {
                    if (response.items.isEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            key: const Key('schedules_empty_state'),
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  RemixIcons.calendar_line,
                                  size: 48,
                                  color: tokens.inkMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  l10n.schedulesEmptyTitle,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.displayTextStyle(
                                    context,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  l10n.schedulesEmptyMessage,
                                  textAlign: TextAlign.center,
                                  style: typography.body.sm.copyWith(
                                    color: tokens.inkMuted,
                                    height: 1.4,
                                  ),
                                ),
                                if (response.page > 1) ...[
                                  const SizedBox(height: 16),
                                  FButton(
                                    key: const Key(
                                      'schedules_empty_prev_page_button',
                                    ),
                                    variant: FButtonVariant.outline,
                                    prefix: const Icon(
                                      RemixIcons.arrow_left_s_line,
                                      size: 16,
                                    ),
                                    onPress: () => filterNotifier.setPage(
                                      response.totalPages > 0 &&
                                              response.totalPages <
                                                  response.page
                                          ? response.totalPages
                                          : response.page - 1,
                                    ),
                                    child: Text(l10n.schedulesPreviousPage),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (response.page > 1)
                            SchedulesPaginationControls(
                              currentPage: response.page,
                              totalPages: response.totalPages,
                              totalItems: response.total,
                              onPrevious: () =>
                                  filterNotifier.setPage(response.page - 1),
                              onNext: null,
                            ),
                        ],
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        // Decide table vs cards from actual remaining width after sidebar.
                        final useTable =
                            constraints.maxWidth >= 780 && textScale <= 1.25;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!useTable)
                              Column(
                                key: const Key('schedules_compact_list'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final item in response.items)
                                    ScheduleCard(
                                      schedule: item,
                                      onTap: () =>
                                          context.push('/schedules/${item.id}'),
                                    ),
                                ],
                              )
                            else
                              Column(
                                key: const Key('schedules_table_list'),
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  // Table Header
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.paperAlt,
                                      borderRadius: BorderRadius.circular(
                                        tokens.innerRadius,
                                      ),
                                      border: Border.all(
                                        color: tokens.borderColor,
                                        width: tokens.borderWidth,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            l10n.schedulesColDateTime,
                                            style: typography.body.sm.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            l10n.schedulesColFacilityWilayah,
                                            style: typography.body.sm.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            l10n.schedulesColStatus,
                                            style: typography.body.sm.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 3,
                                          child: Text(
                                            l10n.schedulesColAssignedStaff,
                                            style: typography.body.sm.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            l10n.schedulesColAttendance,
                                            style: typography.body.sm.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            l10n.childCardDoses,
                                            style: typography.body.sm.copyWith(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  for (final item in response.items)
                                    ScheduleTableRow(
                                      schedule: item,
                                      onTap: () =>
                                          context.push('/schedules/${item.id}'),
                                    ),
                                ],
                              ),
                            SchedulesPaginationControls(
                              currentPage: response.page,
                              totalPages: response.totalPages,
                              totalItems: response.total,
                              onPrevious: response.hasPreviousPage
                                  ? () => filterNotifier.setPage(
                                      response.page - 1,
                                    )
                                  : null,
                              onNext: response.hasNextPage
                                  ? () => filterNotifier.setPage(
                                      response.page + 1,
                                    )
                                  : null,
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
