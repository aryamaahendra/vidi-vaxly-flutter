import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import 'child_card_header.dart';

class CardFact {
  const CardFact(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;
}

/// Dose details for the overdue preview.
class ChildCardFacts extends StatelessWidget {
  const ChildCardFacts({
    super.key,
    required this.layout,
    required this.facts,
    required this.location,
  });
  final ChildCardLayout layout;
  final List<CardFact> facts;
  final String location;

  @override
  Widget build(BuildContext context) {
    final t = context.visualTokens;
    final body = context.theme.typography.body;
    final accent = t.crimson;
    final tint = t.coralSoft;
    final portrait = layout == ChildCardLayout.portrait;
    final place = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(RemixIcons.map_pin_line, size: 16, color: t.inkMuted),
        const SizedBox(width: 6),
        Flexible(
          child: Text(location, style: body.xs.copyWith(color: t.inkMuted)),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (facts.isNotEmpty)
          switch (layout) {
            ChildCardLayout.mosaic => LayoutBuilder(
              builder: (context, box) {
                final scale =
                    MediaQuery.textScalerOf(context).scale(body.sm.fontSize!) /
                    body.sm.fontSize!;
                final pair = box.maxWidth >= 280 * scale;
                final tiles = [
                  for (final fact in facts)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(t.innerRadius),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: _FactText(fact, color: accent, large: true),
                      ),
                    ),
                ];
                // Let the first tile span the row when the count is odd.
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    if (!pair)
                      ...tiles
                    else ...[
                      if (tiles.length.isOdd) tiles.first,
                      for (var i = tiles.length % 2; i < tiles.length; i += 2)
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 8,
                            children: [
                              Expanded(child: tiles[i]),
                              Expanded(child: tiles[i + 1]),
                            ],
                          ),
                        ),
                    ],
                  ],
                );
              },
            ),
            ChildCardLayout.trail => Column(
              children: [
                for (final (index, fact) in facts.indexed)
                  Stack(
                    children: [
                      if (index < facts.length - 1)
                        Positioned(
                          left: 16,
                          top: 30,
                          bottom: 0,
                          child: FDivider(
                            axis: .vertical,
                            style: .delta(
                              color: t.divider,
                              width: 1,
                              padding: .value(EdgeInsets.zero),
                            ),
                          ),
                        ),
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: index < facts.length - 1 ? 14 : 0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tint,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(7),
                                child: Icon(fact.icon, size: 18, color: accent),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: _FactText(fact, color: accent)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            ChildCardLayout.ticket => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (final fact in facts) ...[
                  FDivider(
                    style: .delta(
                      color: t.divider,
                      width: 1,
                      padding: .value(EdgeInsets.zero),
                    ),
                  ),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        fact.label,
                        style: body.sm.copyWith(color: t.inkMuted),
                      ),
                      Text(
                        fact.value,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: body.sm.fontSize,
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
                FDivider(
                  style: .delta(
                    color: t.divider,
                    width: 1,
                    padding: .value(EdgeInsets.zero),
                  ),
                ),
              ],
            ),
            ChildCardLayout.portrait => Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final fact in facts)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(t.innerRadius),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(fact.icon, color: accent, size: 18),
                          const SizedBox(width: 8),
                          Flexible(child: _FactText(fact, color: accent)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          },
        if (portrait) Center(child: place) else place,
      ],
    );
  }
}

class _FactText extends StatelessWidget {
  const _FactText(this.fact, {required this.color, this.large = false});
  final CardFact fact;
  final Color color;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(fact.label, style: body.xs.copyWith(color: color)),
        Text(
          fact.value,
          style: AppTheme.monoTextStyle(
            context,
            fontSize: large ? body.lg.fontSize : body.sm.fontSize,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
