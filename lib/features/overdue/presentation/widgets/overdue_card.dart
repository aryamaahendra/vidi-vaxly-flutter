import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';

/// Outreach card for an overdue child, optimized for compact mobile viewports.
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

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  void _copyPhoneNumber(BuildContext context, String phone) {
    Clipboard.setData(ClipboardData(text: phone));
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied $phone to clipboard'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final clinicalColors =
        theme.extension<ClinicalStatusColors>() ??
        (theme.brightness == Brightness.dark
            ? ClinicalStatusColors.dark
            : ClinicalStatusColors.light);

    final primaryGuardian = child.guardians.firstOrNull;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: AppSurfaceCard(
        key: Key('overdue_card_${child.id}'),
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Avatar, Child Name, MRID, and Days Overdue Badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InitialsAvatar(
                  name: child.name,
                  seed: child.medicalRecordId,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        style: AppTheme.displayTextStyle(context, fontSize: 16),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        child.medicalRecordId,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Prominent days overdue badge
                Container(
                  key: Key('overdue_badge_${child.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: clinicalColors.overdueContainer,
                    borderRadius: BorderRadius.circular(tokens.badgeRadius),
                    border: Border.all(
                      color: tokens.isSoft
                          ? clinicalColors.overdue.withValues(alpha: 0.3)
                          : tokens.borderColor,
                      width: tokens.borderWidth,
                    ),
                  ),
                  child: Text(
                    '${child.daysOverdue}d overdue',
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: clinicalColors.onOverdueContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Demographic info pills
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                _infoItem(
                  theme,
                  tokens,
                  Icons.cake_outlined,
                  '${_formatDate(child.dateOfBirth)} (${_formatAge(child.dateOfBirth)})',
                ),
                _infoItem(
                  theme,
                  tokens,
                  child.sex == ChildSex.male ? Icons.male : Icons.female,
                  child.sex == ChildSex.male ? 'Male' : 'Female',
                ),
                _infoItem(
                  theme,
                  tokens,
                  Icons.location_on_outlined,
                  child.wilayahName,
                ),
                if (child.facilityName != null &&
                    child.facilityName!.trim().isNotEmpty)
                  _infoItem(
                    theme,
                    tokens,
                    Icons.local_hospital_outlined,
                    child.facilityName!,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Overdue Vaccine Doses section
            if (child.overdueDoses.isNotEmpty) ...[
              Text(
                'Overdue Doses:',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: child.overdueDoses.map((dose) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: clinicalColors.overdueContainer.withValues(
                        alpha: 0.5,
                      ),
                      borderRadius: BorderRadius.circular(
                        tokens.isSoft ? 8 : 6,
                      ),
                      border: Border.all(
                        color: tokens.isSoft
                            ? clinicalColors.overdue.withValues(alpha: 0.25)
                            : tokens.borderColor,
                        width: tokens.isSoft ? 1.0 : 1.25,
                      ),
                    ),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        Icon(
                          Icons.vaccines_outlined,
                          size: 14,
                          color: clinicalColors.overdue,
                        ),
                        Text(
                          '${dose.vaccineName} ${dose.doseNumber}',
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: clinicalColors.onOverdueContainer,
                          ),
                        ),
                        Text(
                          '(Due: ${_formatDate(dose.dueDate)})',
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 11,
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
            ],

            // Guardian Contact Section
            if (primaryGuardian != null) ...[
              Divider(height: 1, color: tokens.divider),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.person_outline, size: 16, color: tokens.inkMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${primaryGuardian.name}${primaryGuardian.relationship != null ? ' (${primaryGuardian.relationship})' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (primaryGuardian.phone != null &&
                      primaryGuardian.phone!.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      key: Key('copy_phone_${child.id}'),
                      borderRadius: BorderRadius.circular(6),
                      onTap: () =>
                          _copyPhoneNumber(context, primaryGuardian.phone!),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.phone_outlined,
                              size: 14,
                              color: tokens.primarySoftText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              primaryGuardian.phone!,
                              style: AppTheme.monoTextStyle(
                                context,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tokens.primarySoftText,
                              ).copyWith(decoration: TextDecoration.underline),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.copy_rounded,
                              size: 12,
                              color: tokens.primarySoftText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
            ],

            // Action button row: Record Visit
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                key: Key('record_visit_${child.id}'),
                icon: const Icon(Icons.post_add_rounded, size: 18),
                label: const Text('Record Visit'),
                onPressed: onRecordVisit,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoItem(
    ThemeData theme,
    AppVisualTokens tokens,
    IconData icon,
    String text,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: tokens.inkMuted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: tokens.inkMuted),
          ),
        ),
      ],
    );
  }
}
