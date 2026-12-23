import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../providers/schedules_providers.dart';

/// Shared localized label for [EligibleChildrenRosterStatusFilter].
String eligibleStatusFilterLabel(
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

/// Shared localized label for [EligibleChildrenUrgencyFilter].
String eligibleUrgencyFilterLabel(
  EligibleChildrenUrgencyFilter filter,
  AppLocalizations l10n,
) {
  return switch (filter) {
    EligibleChildrenUrgencyFilter.all => l10n.scheduleStatusAll,
    EligibleChildrenUrgencyFilter.overdue =>
      l10n.scheduleEligibleUrgencyOverdue,
    EligibleChildrenUrgencyFilter.onSchedule =>
      l10n.scheduleEligibleUrgencyOnSchedule,
  };
}

/// Reusable filter controls (service status, dose urgency, and recommended
/// vaccine) shared by the compact bottom sheet and the wide inline panel.
class EligibleChildrenFilterControls extends StatelessWidget {
  const EligibleChildrenFilterControls({
    super.key,
    required this.allChildren,
    required this.filter,
    required this.onChanged,
  });

  final List<EligibleChild> allChildren;
  final EligibleChildrenRosterFilter filter;
  final ValueChanged<EligibleChildrenRosterFilter> onChanged;

  static const _allVaccinesValue = '__all__';

  int _statusCount(EligibleChildrenRosterStatusFilter status) {
    return switch (status) {
      EligibleChildrenRosterStatusFilter.all => allChildren.length,
      EligibleChildrenRosterStatusFilter.pending =>
        allChildren
            .where((c) => c.serviceStatus == EligibleChildServiceStatus.pending)
            .length,
      EligibleChildrenRosterStatusFilter.partial =>
        allChildren
            .where((c) => c.serviceStatus == EligibleChildServiceStatus.partial)
            .length,
      EligibleChildrenRosterStatusFilter.served =>
        allChildren
            .where((c) => c.serviceStatus == EligibleChildServiceStatus.served)
            .length,
    };
  }

  int _urgencyCount(EligibleChildrenUrgencyFilter urgency) {
    return switch (urgency) {
      EligibleChildrenUrgencyFilter.all => allChildren.length,
      EligibleChildrenUrgencyFilter.overdue =>
        allChildren
            .where((c) => c.suggestedDoses.any((d) => d.isOverdue))
            .length,
      EligibleChildrenUrgencyFilter.onSchedule =>
        allChildren
            .where((c) => !c.suggestedDoses.any((d) => d.isOverdue))
            .length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final vaccines = extractAvailableVaccines(allChildren);
    final selectedVaccine = filter.vaccineName ?? _allVaccinesValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.scheduleEligibleFilterServiceStatus,
          style: typography.body.xs.copyWith(
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final status in EligibleChildrenRosterStatusFilter.values)
              AppFilterChip(
                key: Key('eligible_filter_status_${status.name}'),
                label:
                    '${eligibleStatusFilterLabel(status, l10n)} (${_statusCount(status)})',
                selected: filter.status == status,
                onSelected: (_) => onChanged(filter.copyWith(status: status)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          l10n.scheduleEligibleFilterUrgency,
          style: typography.body.xs.copyWith(
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final urgency in EligibleChildrenUrgencyFilter.values)
              AppFilterChip(
                key: Key('eligible_filter_urgency_${urgency.name}'),
                label:
                    '${eligibleUrgencyFilterLabel(urgency, l10n)} (${_urgencyCount(urgency)})',
                selected: filter.urgency == urgency,
                onSelected: (_) => onChanged(filter.copyWith(urgency: urgency)),
              ),
          ],
        ),
        if (vaccines.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            l10n.overdueFilterVaccine,
            style: typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 8),
          KeyedSubtree(
            key: const Key('eligible_filter_vaccine_select'),
            child: FSelect<String>(
              key: ValueKey(
                'eligible_filter_vaccine_${selectedVaccine}_${l10n.localeName}',
              ),
              control: FSelectControl.managed(
                initial: selectedVaccine,
                onChange: (value) {
                  if (value == null || value == _allVaccinesValue) {
                    onChanged(filter.copyWith(clearVaccineName: true));
                  } else {
                    onChanged(filter.copyWith(vaccineName: value));
                  }
                },
              ),
              hint: l10n.scheduleEligibleFilterAllVaccines,
              items: {
                l10n.scheduleEligibleFilterAllVaccines: _allVaccinesValue,
                for (final name in vaccines) name: name,
              },
            ),
          ),
        ],
      ],
    );
  }
}
