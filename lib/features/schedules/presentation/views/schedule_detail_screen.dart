import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/schedules_providers.dart';
import '../widgets/eligible_children_section.dart';
import '../widgets/schedule_header_card.dart';
import '../widgets/staff_conflicts_banner.dart';
import '../widgets/vaccine_summary_section.dart';

/// Read-only Posyandu Schedule Detail screen (`/schedules/:id`).
class ScheduleDetailScreen extends ConsumerStatefulWidget {
  const ScheduleDetailScreen({super.key, required this.scheduleId});

  final String scheduleId;

  @override
  ConsumerState<ScheduleDetailScreen> createState() =>
      _ScheduleDetailScreenState();
}

class _ScheduleDetailScreenState extends ConsumerState<ScheduleDetailScreen> {
  EligibleChildrenRosterStatusFilter _statusFilter =
      EligibleChildrenRosterStatusFilter.all;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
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
    final detailAsync = ref.watch(scheduleDetailProvider(widget.scheduleId));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/schedules');
        }
      },
      child: FScaffold(
        childPad: false,
        header: FHeader.nested(
          title: Text(l10n.scheduleDetailTitle),
          prefixes: [
            FHeaderAction.back(
              key: const Key('schedule_detail_back_button'),
              onPress: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/schedules');
                }
              },
            ),
          ],
        ),
        child: ContentConstraint(
          maxWidth: 1200,
          padding: EdgeInsets.zero,
          child: detailAsync.when(
            loading: () => const Center(child: FCircularProgress()),
            error: (error, _) {
              final message = localizeError(error, l10n);
              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  24,
                  24,
                  context.floatingDockBottomPadding,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        RemixIcons.error_warning_line,
                        size: 48,
                        color: context.visualTokens.crimson,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: typography.body.md.copyWith(
                          color: context.visualTokens.crimson,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FButton(
                        prefix: const Icon(RemixIcons.refresh_line, size: 18),
                        onPress: () => ref.invalidate(
                          scheduleDetailProvider(widget.scheduleId),
                        ),
                        child: Text(l10n.commonRetry),
                      ),
                    ],
                  ),
                ),
              );
            },
            data: (detail) {
              final filteredChildren = filterEligibleChildren(
                children: detail.eligibleChildren,
                statusFilter: _statusFilter,
                searchQuery: _searchController.text,
              );

              return SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  context.floatingDockBottomPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Staff conflict warning banner (conditional)
                    if (detail.hasStaffConflicts) ...[
                      StaffConflictsBanner(
                        conflicts: detail.staffConflicts,
                        onConflictTap: (conflictScheduleId) {
                          context.push('/schedules/$conflictScheduleId');
                        },
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Session logistics header card
                    ScheduleHeaderCard(detail: detail),
                    const SizedBox(height: 16),

                    // Vaccine Preparation Summary
                    VaccineSummarySection(summary: detail.vaccineSummary),
                    const SizedBox(height: 16),

                    // Eligible Children Roster
                    EligibleChildrenSection(
                      totalChildrenInSchedule: detail.eligibleChildren.length,
                      filteredChildren: filteredChildren,
                      currentFilter: _statusFilter,
                      searchController: _searchController,
                      sessionDate: detail.scheduledDate,
                      onFilterChanged: (filter) {
                        setState(() => _statusFilter = filter);
                      },
                      onChildTap: (child) {
                        context.push('/children/${child.canonicalChildId}');
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
