import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/child_card_header.dart';
import 'dashboard_section_header.dart';

/// Layout switcher for the overdue preview.
class DashboardCardList extends StatefulWidget {
  const DashboardCardList({
    super.key,
    required this.header,
    required this.itemCount,
    required this.itemBuilder,
    required this.empty,
  });

  final DashboardSectionHeader header;
  final int itemCount;
  final Widget Function(int index, ChildCardLayout layout) itemBuilder;
  final Widget empty;

  @override
  State<DashboardCardList> createState() => _DashboardCardListState();
}

class _DashboardCardListState extends State<DashboardCardList> {
  ChildCardLayout layout = ChildCardLayout.mosaic;

  @override
  Widget build(BuildContext context) {
    const layouts = ChildCardLayout.values;
    final position = '${layout.index + 1}/${layouts.length}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.header,
        if (widget.itemCount > 0)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FButton(
              variant: .outline,
              size: .lg,
              mainAxisSize: .min,
              prefix: const Icon(RemixIcons.layout_2_line, size: 18),
              onPress: () => setState(() {
                layout = layouts[(layout.index + 1) % layouts.length];
              }),
              child: Flexible(
                child: Text('${context.l10n.homeSwitchLayout} $position'),
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (widget.itemCount == 0) widget.empty,
        for (var i = 0; i < widget.itemCount; i++)
          widget.itemBuilder(i, layout),
      ],
    );
  }
}
