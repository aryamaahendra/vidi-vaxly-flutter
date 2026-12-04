import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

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
    showFToast(
      context: context,
      title: Text('Copied $phone to clipboard'),
      icon: const Icon(FLucideIcons.check),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;
    final clinicalColors = theme.extension<ClinicalStatusColors>();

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
                      color: tokens.borderColor,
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
                  FLucideIcons.cake,
                  '${_formatDate(child.dateOfBirth)} (${_formatAge(child.dateOfBirth)})',
                ),
                _infoItem(
                  theme,
                  tokens,
                  FLucideIcons.user,
                  child.sex == ChildSex.male ? 'Male' : 'Female',
                ),
                _infoItem(
                  theme,
                  tokens,
                  FLucideIcons.mapPin,
                  child.wilayahName,
                ),
                if (child.facilityName != null &&
                    child.facilityName!.trim().isNotEmpty)
                  _infoItem(
                    theme,
                    tokens,
                    FLucideIcons.building2,
                    child.facilityName!,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Overdue Vaccine Doses section
            if (child.overdueDoses.isNotEmpty) ...[
              Text(
                'Overdue Doses:',
                style: theme.typography.body.xs.copyWith(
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
                      border: Border.all(
                        color: tokens.borderColor,
                        width: 1.25,
                      ),
                    ),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      runSpacing: 2,
                      children: [
                        Icon(
                          FLucideIcons.syringe,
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
              const FDivider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(FLucideIcons.user, size: 16, color: tokens.inkMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${primaryGuardian.name}${primaryGuardian.relationship != null ? ' (${primaryGuardian.relationship})' : ''}',
                      style: theme.typography.body.xs.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (primaryGuardian.phone != null &&
                      primaryGuardian.phone!.trim().isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(
                      child: GestureDetector(
                        key: Key('copy_phone_${child.id}'),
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
                                FLucideIcons.phone,
                                size: 14,
                                color: tokens.primarySoftText,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  primaryGuardian.phone!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      AppTheme.monoTextStyle(
                                        context,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: tokens.primarySoftText,
                                      ).copyWith(
                                        decoration: TextDecoration.underline,
                                      ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                FLucideIcons.copy,
                                size: 12,
                                color: tokens.primarySoftText,
                              ),
                            ],
                          ),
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
              child: LayoutBuilder(
                builder: (context, constraints) => FButton(
                  key: Key('record_visit_${child.id}'),
                  variant: FButtonVariant.secondary,
                  prefix: const Icon(FLucideIcons.filePlus2, size: 18),
                  onPress: onRecordVisit,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (constraints.maxWidth - 48).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: const Text(
                      'Record Visit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoItem(
    FThemeData theme,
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
            style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
        ),
      ],
    );
  }
}
