import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:intl/intl.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/child_card_header.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/overdue_guardian_row.dart';
import '../../../../shared/widgets/status_badge.dart';
import 'overdue_dose_timeline.dart';

enum _Action { detail, visit }

class HomeOverdueCard extends StatelessWidget {
  const HomeOverdueCard({
    super.key,
    required this.child,
    required this.lastVisit,
    required this.onDetail,
    required this.onRecordVisit,
  });

  final OverdueChild child;
  final DateTime? lastVisit;
  final VoidCallback onDetail;
  final VoidCallback onRecordVisit;

  Future<void> _open(BuildContext context) async {
    final action = await showFSheet<_Action>(
      context: context,
      side: FLayout.btt,
      mainAxisMaxRatio: 0.9,
      useRootNavigator: true,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: context.visualTokens.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(context.visualTokens.modalRadius),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: _OverdueSheet(child: child, lastVisit: lastVisit),
      ),
    );
    if (!context.mounted) return;
    switch (action) {
      case _Action.detail:
        onDetail();
      case _Action.visit:
        onRecordVisit();
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('overdue_card_${child.id}'),
        onTap: () => _open(context),
        child: _Summary(child: child, lastVisit: lastVisit, preview: true),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.child,
    required this.lastVisit,
    required this.preview,
  });
  final OverdueChild child;
  final DateTime? lastVisit;
  final bool preview;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = DateFormat.yMMMd(l10n.localeName);
    final status = StatusBadge(
      key: Key('overdue_badge_${child.id}'),
      type: StatusBadgeType.overdue,
      compact: true,
      label: formatOverdueDuration(child.daysOverdue, l10n: l10n),
    );
    final divider = FDivider(
      style: .delta(
        color: context.visualTokens.divider,
        width: 1,
        padding: .value(EdgeInsets.zero),
      ),
    );
    final heading = context.theme.typography.body.sm.copyWith(
      fontWeight: FontWeight.w700,
    );
    final age = _Field(
      l10n.growthTableColAge,
      formatChildAge(child.dateOfBirth, l10n: l10n),
      numeric: true,
    );
    final sex = _Field(l10n.childrenColSex, child.sex.localizedLabel(l10n));
    final visit = _Field(
      l10n.homeChildLastVisit,
      lastVisit == null ? '—' : date.format(lastVisit!),
      numeric: true,
    );
    final location = _Field(
      l10n.childrenColWilayah,
      child.wilayahName.isEmpty ? '—' : child.wilayahName,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: preview ? 12 : 20,
      children: [
        ChildCardHeader(
          id: child.id,
          name: child.name,
          recordLabel: child.medicalRecordId,
          compactIdentity: true,
          status: preview ? null : status,
        ),
        if (preview) ...[
          divider,
          _Pair(_Field(l10n.childrenColStatus, '', badge: status), age),
          _Pair(
            sex,
            _Field(
              l10n.homeGuardianParent,
              child.guardians.firstOrNull?.name ?? '—',
            ),
          ),
          _Pair(location, visit),
        ] else ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.homeChildInfo, style: heading),
              _Pair(age, sex),
              _Pair(
                _Field(
                  l10n.childDemoDateOfBirth,
                  date.format(child.dateOfBirth),
                  numeric: true,
                ),
                visit,
              ),
              location,
              _Field(
                l10n.visitFacilityReadonlyLabel,
                child.facilityName ?? '—',
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.homeGuardianParent, style: heading),
              if (child.guardians.isEmpty) Text(l10n.guardiansEmpty),
              for (final (i, guardian) in child.guardians.indexed)
                OverdueGuardianRow(
                  guardian: guardian,
                  copyButtonKey: Key(
                    i == 0
                        ? 'copy_phone_${child.id}'
                        : 'copy_phone_${child.id}_$i',
                  ),
                ),
            ],
          ),
        ],
        if (child.overdueDoses.isNotEmpty) ...[
          if (preview) divider,
          OverdueDoseTimeline(doses: child.overdueDoses, preview: preview),
        ],
      ],
    );
  }
}

class _Pair extends StatelessWidget {
  const _Pair(this.left, this.right);
  final Widget left;
  final Widget right;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      Expanded(child: left),
      Expanded(child: right),
    ],
  );
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value, {this.numeric = false, this.badge});
  final String label;
  final String value;
  final bool numeric;
  final StatusBadge? badge;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [
        Text(label, style: body.xs.copyWith(color: tokens.inkMuted)),
        badge ??
            Text(
              value,
              style: numeric
                  ? AppTheme.monoTextStyle(
                      context,
                      fontSize: body.sm.fontSize,
                      color: tokens.ink,
                      fontWeight: FontWeight.w600,
                    )
                  : body.sm.copyWith(fontWeight: FontWeight.w600),
            ),
      ],
    );
  }
}

class _OverdueSheet extends StatelessWidget {
  const _OverdueSheet({required this.child, required this.lastVisit});
  final OverdueChild child;
  final DateTime? lastVisit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final detail = FButton(
      key: Key('child_detail_${child.id}'),
      variant: .outline,
      size: .lg,
      onPress: () => navigator.pop(_Action.detail),
      child: Flexible(
        child: Text(l10n.overdueCardChildDetail, textAlign: TextAlign.center),
      ),
    );
    final visit = FButton(
      key: Key('record_visit_${child.id}'),
      variant: .primary,
      size: .lg,
      prefix: const Icon(RemixIcons.add_line, size: 18),
      onPress: () => navigator.pop(_Action.visit),
      child: Flexible(
        child: Text(l10n.childDetailVisit, textAlign: TextAlign.center),
      ),
    );
    return SafeArea(
      top: false,
      child: ContentConstraint(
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
                    color: context.visualTokens.divider,
                    padding: .value(EdgeInsets.zero),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.homeOverdueDetails,
                    style: context.theme.typography.body.lg.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                FButton.icon(
                  variant: .ghost,
                  size: .lg,
                  semanticsLabel: l10n.homeClose,
                  onPress: () => navigator.pop(),
                  child: const Icon(RemixIcons.close_line, size: 20),
                ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: _Summary(
                  child: child,
                  lastVisit: lastVisit,
                  preview: false,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 12),
              child: LayoutBuilder(
                builder: (context, box) {
                  if (box.maxWidth <
                      290 * MediaQuery.textScalerOf(context).scale(1)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: [detail, visit],
                    );
                  }
                  return Row(
                    spacing: 10,
                    children: [
                      Expanded(child: detail),
                      Expanded(child: visit),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
