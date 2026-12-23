import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/schedules_providers.dart';
import 'eligible_child_card.dart';
import 'eligible_children_table.dart';

String _localizedFilterLabel(
  EligibleChildrenRosterStatusFilter filter,
  AppLocalizations l10n,
) {
  return switch (filter) {
    EligibleChildrenRosterStatusFilter.all => l10n.scheduleStatusAll,
    EligibleChildrenRosterStatusFilter.pending =>
      l10n.eligibleChildStatusPending,
    EligibleChildrenRosterStatusFilter.partial =>
      l10n.eligibleChildStatusPartial,
    EligibleChildrenRosterStatusFilter.served => l10n.eligibleChildStatusServed,
  };
}

/// Eligible children roster with search, status filter chips, and responsive
/// cards (reusing the Home overdue card + detail sheet) or wide table.
class EligibleChildrenSection extends StatelessWidget {
  const EligibleChildrenSection({
    super.key,
    required this.totalChildrenInSchedule,
    required this.filteredChildren,
    required this.currentFilter,
    required this.searchController,
    required this.onFilterChanged,
    required this.onChildDetail,
    required this.onRecordVisit,
    this.sessionDate,
  });

  final int totalChildrenInSchedule;
  final List<EligibleChild> filteredChildren;
  final EligibleChildrenRosterStatusFilter currentFilter;
  final TextEditingController searchController;
  final ValueChanged<EligibleChildrenRosterStatusFilter> onFilterChanged;
  final ValueChanged<EligibleChild> onChildDetail;
  final ValueChanged<EligibleChild> onRecordVisit;
  final DateTime? sessionDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final textScale = MediaQuery.textScalerOf(context).scale(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.scheduleEligibleChildrenTitle,
                style: AppTheme.displayTextStyle(context, fontSize: 17),
              ),
            ),
            Text(
              '${filteredChildren.length} / $totalChildrenInSchedule',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.inkMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        FTextField(
          control: FTextFieldControl.managed(controller: searchController),
          hint: l10n.scheduleEligibleSearchHint,
          prefixBuilder: (context, style, states) => const Padding(
            padding: EdgeInsetsDirectional.only(start: 12),
            child: Icon(RemixIcons.search_line, size: 20),
          ),
          suffixBuilder: (context, style, states) =>
              searchController.text.isNotEmpty
              ? Semantics(
                  label: l10n.commonClearSearch,
                  button: true,
                  child: FButton.icon(
                    variant: FButtonVariant.ghost,
                    onPress: () => searchController.clear(),
                    child: const Icon(RemixIcons.close_line, size: 18),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 10),

        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final filter in EligibleChildrenRosterStatusFilter.values)
              AppFilterChip(
                label: _localizedFilterLabel(filter, l10n),
                selected: currentFilter == filter,
                onSelected: (_) => onFilterChanged(filter),
              ),
          ],
        ),
        const SizedBox(height: 12),

        if (totalChildrenInSchedule == 0)
          AppSurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.scheduleEligibleEmpty,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          )
        else if (filteredChildren.isEmpty)
          AppSurfaceCard(
            padding: const EdgeInsets.all(24),
            child: Text(
              l10n.scheduleEligibleEmptyFiltered,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: tokens.inkMuted),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final useTable = constraints.maxWidth >= 780 && textScale <= 1.25;
              if (useTable) {
                return EligibleChildrenTable(
                  children: filteredChildren,
                  sessionDate: sessionDate,
                  onChildDetail: onChildDetail,
                  onRecordVisit: onRecordVisit,
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final child in filteredChildren)
                    EligibleChildCard(
                      child: child,
                      sessionDate: sessionDate,
                      onDetail: () => onChildDetail(child),
                      onRecordVisit: () => onRecordVisit(child),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}
