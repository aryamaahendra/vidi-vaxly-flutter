import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../models/posyandu_schedule.dart';
import 'app_surface_card.dart';
import 'status_badge.dart';

/// Active-day agenda card for a single Posyandu schedule.
///
/// Shared by the Home dashboard preview and the Jadwal Posyandu screen.
/// Omits the date line because the surrounding calendar strip already anchors
/// the active day, keeping the card focused on session time, status, facility,
/// location, planned vaccine doses, and attendance progress.
class ScheduleAgendaCard extends StatelessWidget {
  const ScheduleAgendaCard({
    super.key,
    required this.schedule,
    this.cardKey,
    this.onTap,
  });

  final PosyanduScheduleListItem schedule;

  /// Optional key placed on the inner tappable [AppSurfaceCard].
  final Key? cardKey;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final eligibleCount = schedule.eligibleChildrenCount;
    final servedCount = schedule.servedChildrenCount;
    final dosesCount = schedule.totalSuggestedDoses;
    final progress = eligibleCount > 0
        ? (servedCount / eligibleCount).clamp(0.0, 1.0)
        : 0.0;
    final pct = (progress * 100).round();
    final facilityName = schedule.facilityName.trim();
    final wilayahName = schedule.wilayahName?.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: cardKey ?? Key('schedule_agenda_item_${schedule.id}'),
        onTap: onTap ?? () => context.push('/schedules/${schedule.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Row 1: Session time window + compact status badge
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        RemixIcons.hourglass_2_fill,
                        size: 16,
                        color: tokens.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      schedule.formattedTime,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: typography.body.xs.fontSize,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                  ],
                ),
                StatusBadge.fromStatus(schedule.status.toWire(), compact: true),
              ],
            ),
            // Row 2: Facility name + optional location
            if (facilityName.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                facilityName,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: typography.body.md.fontSize,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (wilayahName != null && wilayahName.isNotEmpty) ...[
              SizedBox(height: facilityName.isNotEmpty ? 4 : 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      RemixIcons.map_pin_2_fill,
                      size: 14,
                      color: tokens.inkMuted,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      wilayahName,
                      style: typography.body.xs.copyWith(
                        color: tokens.inkMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            // Row 3: Planned vaccine doses breakdown (all items wrapped;
            // full rows distribute extra width evenly, last row stays natural width).
            if (schedule.vaccineSummary.isNotEmpty) ...[
              const SizedBox(height: 10),
              _DistributedDoseWrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final vaccine in schedule.vaccineSummary)
                    _VaccineDoseChip(vaccine: vaccine),
                ],
              ),
            ],
            const SizedBox(height: 12),
            FDivider(
              style: .delta(
                color: tokens.divider,
                width: 1,
                padding: .value(EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 10),
            // Row 4: Eligible/doses summary + served ratio + progress bar
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  context.l10n.homeScheduleEligibleAndDoses(
                    eligibleCount,
                    dosesCount,
                  ),
                  style: typography.body.xs2.copyWith(
                    color: tokens.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '$servedCount/$eligibleCount ($pct%)',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: typography.body.xs2.fontSize,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            FDeterminateProgress(value: progress),
          ],
        ),
      ),
    );
  }
}

/// Compact pill showing vaccine name and administered/suggested dose counts.
class _VaccineDoseChip extends StatelessWidget {
  const _VaccineDoseChip({required this.vaccine});

  final ScheduleVaccineSummary vaccine;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(tokens.badgeRadius),
        border: Border.all(
          color: tokens.borderColor,
          width: tokens.borderWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              vaccine.vaccineName,
              style: typography.body.xs3.copyWith(
                color: tokens.ink,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${vaccine.administeredDoses}/${vaccine.totalSuggestedDoses}',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: typography.body.xs3.fontSize,
              fontWeight: FontWeight.w600,
              color: tokens.tealDeep,
            ),
          ),
        ],
      ),
    );
  }
}

/// Wraps children into rows, stretching every row except the last to fill
/// the available horizontal width while keeping the last row at natural width.
class _DistributedDoseWrap extends MultiChildRenderObjectWidget {
  const _DistributedDoseWrap({
    this.spacing = 0,
    this.runSpacing = 0,
    super.children,
  });

  final double spacing;
  final double runSpacing;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDistributedDoseWrap(spacing, runSpacing);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderDistributedDoseWrap renderObject,
  ) {
    renderObject
      ..spacing = spacing
      ..runSpacing = runSpacing;
  }
}

class _DoseWrapParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderDistributedDoseWrap extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _DoseWrapParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _DoseWrapParentData> {
  _RenderDistributedDoseWrap(this._spacing, this._runSpacing);

  double _spacing;
  double get spacing => _spacing;
  set spacing(double value) {
    if (_spacing == value) return;
    _spacing = value;
    markNeedsLayout();
  }

  double _runSpacing;
  double get runSpacing => _runSpacing;
  set runSpacing(double value) {
    if (_runSpacing == value) return;
    _runSpacing = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DoseWrapParentData) {
      child.parentData = _DoseWrapParentData();
    }
  }

  @override
  void performLayout() {
    final maxWidth = constraints.maxWidth;
    final childLoose = BoxConstraints(maxWidth: maxWidth);

    final rows = <List<RenderBox>>[];
    var currentRow = <RenderBox>[];
    var currentRowWidth = 0.0;

    var child = firstChild;
    while (child != null) {
      child.layout(childLoose, parentUsesSize: true);
      final w = child.size.width;
      final needed = currentRow.isEmpty ? w : currentRowWidth + _spacing + w;
      if (currentRow.isNotEmpty && needed > maxWidth) {
        rows.add(currentRow);
        currentRow = [child];
        currentRowWidth = w;
      } else {
        currentRow.add(child);
        currentRowWidth = needed;
      }
      child = childAfter(child);
    }
    if (currentRow.isNotEmpty) {
      rows.add(currentRow);
    }

    var y = 0.0;
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final isLastRow = i == rows.length - 1;

      if (!isLastRow && maxWidth.isFinite) {
        final naturalSum = row.fold<double>(0, (sum, c) => sum + c.size.width);
        final gaps = _spacing * (row.length - 1);
        final extraPerChild = ((maxWidth - naturalSum - gaps) / row.length)
            .clamp(0.0, double.infinity);
        if (extraPerChild > 0) {
          for (final item in row) {
            item.layout(
              BoxConstraints.tightFor(width: item.size.width + extraPerChild),
              parentUsesSize: true,
            );
          }
        }
      }

      var x = 0.0;
      var rowHeight = 0.0;
      for (final item in row) {
        final parentData = item.parentData! as _DoseWrapParentData;
        parentData.offset = Offset(x, y);
        x += item.size.width + _spacing;
        if (item.size.height > rowHeight) {
          rowHeight = item.size.height;
        }
      }
      y += rowHeight + (isLastRow ? 0 : _runSpacing);
    }

    size = constraints.constrain(Size(maxWidth, y));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
