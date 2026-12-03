import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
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
    final theme = Theme.of(context);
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
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Posyandu Schedule Detail'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back to Schedules',
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/schedules');
              }
            },
          ),
        ),
        body: ContentConstraint(
          maxWidth: 1200,
          padding: EdgeInsets.zero,
          child: detailAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) {
              final message = error is AppException
                  ? error.message
                  : 'Failed to load Posyandu Schedule';
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 48,
                        color: context.visualTokens.crimson,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: context.visualTokens.crimson,
                        ),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                        onPressed: () => ref.invalidate(
                          scheduleDetailProvider(widget.scheduleId),
                        ),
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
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
                      onFilterChanged: (filter) {
                        setState(() => _statusFilter = filter);
                      },
                      onChildTap: (child) {
                        context.push('/children/${child.canonicalChildId}');
                      },
                    ),
                    const SizedBox(height: 32),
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
