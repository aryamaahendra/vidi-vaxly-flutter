import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';

/// Semantic color tone for a row in [DoseTimeline].
enum DoseTimelineTone { overdue, administered, due }

/// Display item for a single vaccine dose inside [DoseTimeline].
@immutable
class DoseTimelineItem {
  const DoseTimelineItem({
    required this.title,
    required this.subtitle,
    required this.tone,
    this.tooltipMessage,
  });

  final String title;
  final String subtitle;
  final DoseTimelineTone tone;
  final String? tooltipMessage;
}

/// Vertical timeline listing vaccine doses with hairline connectors.
///
/// When [preview] is true and [items] has more than 3 entries, collapses the
/// middle rows into a "+N more" indicator so cards stay compact.
class DoseTimeline extends StatelessWidget {
  const DoseTimeline({
    super.key,
    required this.heading,
    required this.items,
    required this.preview,
  });

  final String heading;
  final List<DoseTimelineItem> items;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;
    final collapse = preview && items.length > 3;
    final visible = collapse
        ? <DoseTimelineItem?>[items.first, null, items.last]
        : items.cast<DoseTimelineItem?>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$heading (${items.length})',
          style: body.sm.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        for (final (index, item) in visible.indexed)
          Stack(
            children: [
              if (index < visible.length - 1)
                Positioned(
                  left: 14,
                  top: 28,
                  bottom: 0,
                  child: FDivider(
                    axis: .vertical,
                    style: .delta(
                      color: tokens.divider,
                      width: 1,
                      padding: .value(EdgeInsets.zero),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: index == visible.length - 1 ? 0 : 10,
                ),
                child: _DoseTimelineRow(
                  item: item,
                  moreLabel: l10n.homeMoreDoses(items.length - 2),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _DoseTimelineRow extends StatelessWidget {
  const _DoseTimelineRow({required this.item, required this.moreLabel});

  final DoseTimelineItem? item;
  final String moreLabel;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;

    final (Color bg, Color fg, IconData icon) = switch (item?.tone) {
      DoseTimelineTone.overdue => (
        tokens.coralSoft,
        tokens.crimson,
        RemixIcons.syringe_line,
      ),
      DoseTimelineTone.administered => (
        tokens.primarySoft,
        tokens.primarySoftText,
        RemixIcons.check_line,
      ),
      DoseTimelineTone.due => (
        tokens.ochreSoft,
        tokens.warnText,
        RemixIcons.syringe_line,
      ),
      null => (tokens.coralSoft, tokens.crimson, RemixIcons.more_line),
    };

    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(shape: BoxShape.circle, color: bg),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: ExcludeSemantics(child: Icon(icon, size: 16, color: fg)),
          ),
        ),
        Expanded(
          child: item == null
              ? Text(moreLabel, style: body.sm.copyWith(color: tokens.inkMuted))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item!.title,
                      style: body.sm.copyWith(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      item!.subtitle,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: body.xs.fontSize,
                        color: fg,
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );

    final tooltip = item?.tooltipMessage;
    if (tooltip != null && tooltip.isNotEmpty) {
      return FTooltip(
        tipBuilder: (context, controller) => Text(tooltip),
        child: row,
      );
    }
    return row;
  }
}
