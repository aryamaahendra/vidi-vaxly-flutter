import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/app_surface_card.dart';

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

  String _formatAge(DateTime dob) {
    final now = DateTime.now();
    int months = (now.year - dob.year) * 12 + now.month - dob.month;
    if (now.day < dob.day) months--;
    if (months < 0) months = 0;

    final years = months ~/ 12;
    final remainingMonths = months % 12;

    if (years == 0) {
      return '$remainingMonths mo';
    } else if (remainingMonths == 0) {
      return '$years yr';
    } else {
      return '$years yr $remainingMonths mo';
    }
  }

  void _copyPhoneNumber(BuildContext context, String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    showFToast(
      context: context,
      title: Text('Copied $phone'),
      icon: const Icon(FLucideIcons.check),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              ? ' (${d.daysOverdue}d)'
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.displayTextStyle(
                            context,
                            fontSize: 16,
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
                              _formatAge(child.dateOfBirth),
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
                              child.sex == ChildSex.male ? 'Male' : 'Female',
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
                    '${child.daysOverdue}d overdue',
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
                        text: 'Overdue doses: ',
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
            Row(
              children: [
                Expanded(
                  child: _CardActionButton(
                    key: Key('record_visit_${child.id}'),
                    label: 'Record Visit',
                    leadingIcon: FLucideIcons.stethoscope,
                    isPrimary: true,
                    onTap: onRecordVisit,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CardActionButton(
                    key: Key('child_detail_${child.id}'),
                    label: 'Child Detail',
                    trailingIcon: FLucideIcons.chevronRight,
                    isPrimary: false,
                    onTap: onTap,
                  ),
                ),
              ],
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
    final theme = context.theme;
    final tokens = context.visualTokens;
    final hasRelationship =
        guardian.relationship != null &&
        guardian.relationship!.trim().isNotEmpty;
    final label = hasRelationship
        ? '${guardian.name} (${guardian.relationship})'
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
            label: 'Copy $phone',
            child: FTappable(
              key: copyButtonKey,
              onPress: () => onCopyPhone(phone),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 28),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        phone,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 11,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(FLucideIcons.copy, size: 12, color: tokens.ink),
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
          constraints: const BoxConstraints(minHeight: 44),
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
