import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../app/theme.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/l10n/localized_text.dart';
import '../utils/clinical_formatters.dart';
import '../l10n/enum_localizer.dart';
import '../models/overdue.dart';
import 'app_surface_card.dart';
import 'child_card_header.dart';
import 'child_preview_facts.dart';
import 'child_card_facts.dart';
import 'status_badge.dart';

/// Outreach card for an overdue child, matching `OverduePage.tsx`.
class OverdueCard extends StatelessWidget {
  const OverdueCard({
    super.key,
    required this.child,
    required this.onTap,
    required this.onRecordVisit,
    this.layout,
    this.recordVisitLabel,
    this.recordVisitIcon,
  });

  final OverdueChild child;
  final ChildCardLayout? layout;
  final VoidCallback onTap;
  final VoidCallback onRecordVisit;
  final String? recordVisitLabel;
  final IconData? recordVisitIcon;

  void _copyPhoneNumber(BuildContext context, String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    showFToast(
      context: context,
      title: LocalizedText((l10n) => l10n.overdueCardCopiedPhone(phone)),
      icon: const Icon(RemixIcons.check_line),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.theme;
    final tokens = context.visualTokens;

    final hasFacility =
        child.facilityName != null && child.facilityName!.trim().isNotEmpty;
    final locationLine = hasFacility
        ? '${child.facilityName} · ${child.wilayahName}'
        : child.wilayahName;

    final dosesText = layout != null
        ? null
        : child.overdueDoses
              .map((d) {
                final daysSuffix = d.daysOverdue != null
                    ? ' (${formatOverdueDaysShort(d.daysOverdue!, l10n: l10n)})'
                    : '';
                return '${d.vaccineName} ${d.doseNumber}$daysSuffix';
              })
              .join(', ');

    final header = ChildCardHeader(
      layout: layout,
      demographics: layout == null
          ? null
          : '${formatChildAge(child.dateOfBirth, l10n: l10n)} · ${child.sex.localizedLabel(l10n)}',
      id: child.id,
      name: child.name,
      recordLabel: child.medicalRecordId,
      status: StatusBadge(
        key: Key('overdue_badge_${child.id}'),
        type: StatusBadgeType.overdue,
        label: formatOverdueDuration(child.daysOverdue, l10n: l10n),
        icon: RemixIcons.time_line,
        compact: true,
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('overdue_card_${child.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FTappable(
              onPress: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  header,
                  if (layout != null) ...[
                    const SizedBox(height: 12),
                    ChildCardFacts(
                      layout: layout!,
                      location: locationLine,
                      facts: overduePreviewFacts(child, layout!, l10n),
                    ),
                  ] else ...[
                    const SizedBox(height: 12),
                    FDivider(
                      style: .delta(
                        color: tokens.divider,
                        width: 1,
                        padding: .value(EdgeInsets.zero),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          formatChildAge(child.dateOfBirth, l10n: l10n),
                          style: theme.typography.body.xs.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          child.sex.localizedLabel(l10n),
                          style: theme.typography.body.xs.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          locationLine,
                          style: theme.typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Overdue doses highlight box
            if (dosesText != null && child.overdueDoses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tokens.coralSoft,
                  borderRadius: BorderRadius.circular(tokens.innerRadius),
                  border: Border.all(
                    color: tokens.borderColor,
                    width: tokens.borderWidth,
                  ),
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: l10n.overdueCardDosesLabel,
                        style: theme.typography.body.xs.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                        ),
                      ),
                      TextSpan(
                        text: dosesText,
                        style: theme.typography.body.xs.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.crimson,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Guardians list with copyable phone numbers
            if (child.guardians.isNotEmpty) ...[
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < child.guardians.length; i++) ...[
                    if (i > 0) const SizedBox(height: 4),
                    _GuardianRow(
                      guardian: child.guardians[i],
                      copyButtonKey: i == 0
                          ? Key('copy_phone_${child.id}')
                          : Key(
                              'copy_phone_${child.id}_${child.guardians[i].id}',
                            ),
                      onCopyPhone: (phone) => _copyPhoneNumber(context, phone),
                    ),
                  ],
                ],
              ),
            ],

            // Action buttons row: Record Visit + Child Detail
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                final primaryButton = _CardActionButton(
                  key: Key('record_visit_${child.id}'),
                  label: recordVisitLabel ?? l10n.overdueCardRecordVisit,
                  leadingIcon: recordVisitIcon ?? RemixIcons.stethoscope_line,
                  isPrimary: true,
                  onTap: onRecordVisit,
                );
                final detailButton = _CardActionButton(
                  key: Key('child_detail_${child.id}'),
                  label: l10n.overdueCardChildDetail,
                  trailingIcon: RemixIcons.arrow_right_s_line,
                  isPrimary: false,
                  onTap: onTap,
                );

                if (constraints.maxWidth < 290 * textScale) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      primaryButton,
                      const SizedBox(height: 8),
                      detailButton,
                    ],
                  );
                }

                return Row(
                  children: [
                    Expanded(child: primaryButton),
                    const SizedBox(width: 10),
                    Expanded(child: detailButton),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _GuardianRow extends StatelessWidget {
  const _GuardianRow({
    required this.guardian,
    required this.copyButtonKey,
    required this.onCopyPhone,
  });

  final OverdueGuardian guardian;
  final Key copyButtonKey;
  final ValueChanged<String> onCopyPhone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = context.theme;
    final tokens = context.visualTokens;
    final hasRelationship =
        guardian.relationship != null &&
        guardian.relationship!.trim().isNotEmpty;
    final label = hasRelationship
        ? '${guardian.name} (${localizeGuardianRelationship(guardian.relationship!, l10n)})'
        : guardian.name;
    final phone = guardian.phone?.trim();
    final hasPhone = phone != null && phone.isNotEmpty;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(
          label,
          style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
        ),
        if (hasPhone)
          Semantics(
            button: true,
            label: l10n.overdueCardCopyPhoneSemantics(phone),
            child: FTappable(
              key: copyButtonKey,
              onPress: () => onCopyPhone(phone),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          phone,
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: theme.typography.body.xs.fontSize,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      ExcludeSemantics(
                        child: Icon(
                          RemixIcons.file_copy_line,
                          size: 16,
                          color: tokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CardActionButton extends StatelessWidget {
  const _CardActionButton({
    super.key,
    required this.label,
    required this.isPrimary,
    required this.onTap,
    this.leadingIcon,
    this.trailingIcon,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onTap;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return FButton(
      variant: isPrimary ? .primary : .outline,
      size: .lg,
      semanticsLabel: label,
      onPress: onTap,
      prefix: leadingIcon != null ? Icon(leadingIcon, size: 18) : null,
      suffix: trailingIcon != null ? Icon(trailingIcon, size: 18) : null,
      child: Flexible(
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
