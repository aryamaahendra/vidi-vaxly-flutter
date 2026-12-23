import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/eligible_child.dart';
import '../../../../shared/widgets/app_filter_sheet.dart';
import '../providers/schedules_providers.dart';
import 'eligible_children_filter_controls.dart';

/// Opens the Classic + Plush bottom sheet for filtering the schedule detail's
/// eligible children roster on compact viewports (`< 600px`).
///
/// Uses local draft state so dismissing the sheet discards unapplied changes.
Future<EligibleChildrenRosterFilter?> showEligibleChildrenFilterSheet({
  required BuildContext context,
  required List<EligibleChild> allChildren,
  required EligibleChildrenRosterFilter initialFilter,
  required String searchQuery,
}) {
  return showFSheet<EligibleChildrenRosterFilter>(
    context: context,
    side: FLayout.btt,
    mainAxisMaxRatio: 0.85,
    useRootNavigator: true,
    builder: (context) => Container(
      key: const Key('eligible_filter_sheet_container'),
      decoration: BoxDecoration(
        color: context.visualTokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.visualTokens.modalRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: _EligibleChildrenFilterSheetBody(
        allChildren: allChildren,
        initialFilter: initialFilter,
        searchQuery: searchQuery,
      ),
    ),
  );
}

class _EligibleChildrenFilterSheetBody extends StatefulWidget {
  const _EligibleChildrenFilterSheetBody({
    required this.allChildren,
    required this.initialFilter,
    required this.searchQuery,
  });

  final List<EligibleChild> allChildren;
  final EligibleChildrenRosterFilter initialFilter;
  final String searchQuery;

  @override
  State<_EligibleChildrenFilterSheetBody> createState() =>
      _EligibleChildrenFilterSheetBodyState();
}

class _EligibleChildrenFilterSheetBodyState
    extends State<_EligibleChildrenFilterSheetBody> {
  late EligibleChildrenRosterFilter _draft = widget.initialFilter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final matchCount = filterEligibleChildren(
      children: widget.allChildren,
      statusFilter: _draft.status,
      urgencyFilter: _draft.urgency,
      vaccineName: _draft.vaccineName,
      searchQuery: widget.searchQuery,
    ).length;

    return AppFilterSheetScaffold(
      title: l10n.scheduleEligibleFilterTitle,
      body: EligibleChildrenFilterControls(
        allChildren: widget.allChildren,
        filter: _draft,
        onChanged: (next) => setState(() => _draft = next),
      ),
      footer: Row(
        spacing: 10,
        children: [
          Expanded(
            child: FButton(
              key: const Key('eligible_filter_sheet_reset'),
              variant: .outline,
              size: .lg,
              onPress: () =>
                  setState(() => _draft = const EligibleChildrenRosterFilter()),
              child: Text(l10n.commonReset),
            ),
          ),
          Expanded(
            flex: 2,
            child: FButton(
              key: const Key('eligible_filter_sheet_apply'),
              variant: .primary,
              size: .lg,
              onPress: () => navigator.pop(_draft),
              child: Text(l10n.scheduleEligibleFilterApply(matchCount)),
            ),
          ),
        ],
      ),
    );
  }
}
