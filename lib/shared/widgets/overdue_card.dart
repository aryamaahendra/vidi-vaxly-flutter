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

/// Outreach card for an overdue child, matching `OverduePage.tsx`.
class OverdueCard extends StatelessWidget {
  const OverdueCard({
    super.key,
    required this.child,
    required this.onTap,
    required this.onRecordVisit,
  });

  final OverdueChild child;
  final VoidCallback onTap;
  final VoidCallback onRecordVisit;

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

    final dosesText = child.overdueDoses
        .map((d) {
          final daysSuffix = d.daysOverdue != null
              ? ' (${formatOverdueDaysShort(d.daysOverdue!, l10n: l10n)})'
              : '';
          return '${d.vaccineName} ${d.doseNumber}$daysSuffix';
        })
        .join(', ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppSurfaceCard(
        key: Key('overdue_card_${child.id}'),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: Child name + metadata on left, days overdue on right
            FTappable(
              onPress: onTap,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          child.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: theme.typography.body.md.fontSize,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              child.medicalRecordId,
                              style: AppTheme.monoTextStyle(
                                context,
                                fontSize: 12,
                                color: tokens.inkMuted,
                              ),
                            ),
                            Text(
                              '·',
                              style: theme.typography.body.xs.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                            Text(
                              formatChildAge(child.dateOfBirth, l10n: l10n),
                              style: theme.typography.body.xs.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                            Text(
                              '·',
                              style: theme.typography.body.xs.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                            Text(
                              child.sex.localizedLabel(l10n),
                              style: theme.typography.body.xs.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          locationLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.body.xs3.copyWith(
                            fontSize: 11,
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    formatOverdueDuration(child.daysOverdue, l10n: l10n),
                    key: Key('overdue_badge_${child.id}'),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.crimson,
                    ),
                  ),
                ],
              ),
            ),

            // Overdue doses highlight box
            if (child.overdueDoses.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tokens.coralSoft,
                  borderRadius: BorderRadius.circular(tokens.inputRadius),
                  border: Border.all(color: tokens.borderColor, width: 1),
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
                  label: l10n.overdueCardRecordVisit,
                  leadingIcon: RemixIcons.stethoscope_line,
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

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
        ),
        if (hasPhone) ...[
          const SizedBox(width: 8),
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
                      Text(
                        phone,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: theme.typography.body.xs.fontSize,
                          color: tokens.ink,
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
    final theme = context.theme;
    final tokens = context.visualTokens;
    final bg = isPrimary ? tokens.primary : tokens.surface;
    final fg = isPrimary ? tokens.onPrimary : tokens.ink;
    final border = isPrimary ? tokens.borderStrong : tokens.borderColor;

    return Semantics(
      button: true,
      label: label,
      child: FTappable(
        onPress: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(tokens.buttonRadius),
            border: Border.all(color: border, width: tokens.borderWidth),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body.xs.copyWith(
                    fontWeight: isPrimary ? FontWeight.w700 : FontWeight.w600,
                    color: fg,
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 4),
                Icon(trailingIcon, size: 16, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
