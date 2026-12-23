import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/eligible_child.dart';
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
    final tokens = context.visualTokens;
    final navigator = Navigator.of(context);
    final matchCount = filterEligibleChildren(
      children: widget.allChildren,
      statusFilter: _draft.status,
      urgencyFilter: _draft.urgency,
      vaccineName: _draft.vaccineName,
      searchQuery: widget.searchQuery,
    ).length;

    return SafeArea(
      top: false,
      // Use Align(heightFactor: 1) instead of ContentConstraint (Center) so
      // the sheet hugs its content height instead of expanding to maxHeight.
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Center(
                  child: SizedBox(
                    width: 40,
                    child: FDivider(
                      style: .delta(
                        width: 4,
                        color: tokens.divider,
                        padding: .value(EdgeInsets.zero),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.scheduleEligibleFilterTitle,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: context.theme.typography.body.lg.fontSize,
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: EligibleChildrenFilterControls(
                      allChildren: widget.allChildren,
                      filter: _draft,
                      onChanged: (next) => setState(() => _draft = next),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: FButton(
                          key: const Key('eligible_filter_sheet_reset'),
                          variant: .outline,
                          size: .lg,
                          onPress: () => setState(
                            () => _draft = const EligibleChildrenRosterFilter(),
                          ),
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
                          child: Text(
                            l10n.scheduleEligibleFilterApply(matchCount),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
