import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/initials_avatar.dart';

/// Table row view for expanded (desktop/tablet landscape) layouts.
class OverdueTableRow extends StatelessWidget {
  const OverdueTableRow({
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

    return GestureDetector(
      key: Key('overdue_row_${child.id}'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.divider)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // 1. Child Name & MRID
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  InitialsAvatar(
                    name: child.name,
                    seed: child.medicalRecordId,
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          child.name,
                          style: theme.typography.body.sm.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          child.medicalRecordId,
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 11,
                            color: tokens.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 2. Age & Sex
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatAge(child.dateOfBirth),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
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
            ),

            // 3. Wilayah & Facility
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    child.wilayahName,
                    style: theme.typography.body.xs,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (child.facilityName != null &&
                      child.facilityName!.trim().isNotEmpty)
                    Text(
                      child.facilityName!,
                      style: theme.typography.body.xs.copyWith(
                        color: tokens.inkMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),

            // 4. Overdue Doses (Chips in Wrap)
            Expanded(
              flex: 3,
              child: child.overdueDoses.isNotEmpty
                  ? Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: child.overdueDoses.map((dose) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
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
                          child: Text(
                            '${dose.vaccineName} ${dose.doseNumber} (${_formatDate(dose.dueDate)})',
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: clinicalColors.onOverdueContainer,
                            ),
                          ),
                        );
                      }).toList(),
                    )
                  : Text('-', style: theme.typography.body.xs),
            ),

            // 5. Guardian Contact (with tap-to-copy phone)
            Expanded(
              flex: 3,
              child: primaryGuardian != null
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${primaryGuardian.name}${primaryGuardian.relationship != null ? ' (${primaryGuardian.relationship})' : ''}',
                          style: theme.typography.body.xs.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (primaryGuardian.phone != null &&
                            primaryGuardian.phone!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          GestureDetector(
                            key: Key('copy_phone_${child.id}'),
                            onTap: () => _copyPhoneNumber(
                              context,
                              primaryGuardian.phone!,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  FLucideIcons.phone,
                                  size: 12,
                                  color: tokens.primarySoftText,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    primaryGuardian.phone!,
                                    style:
                                        AppTheme.monoTextStyle(
                                          context,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: tokens.primarySoftText,
                                        ).copyWith(
                                          decoration: TextDecoration.underline,
                                        ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  FLucideIcons.copy,
                                  size: 11,
                                  color: tokens.primarySoftText,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    )
                  : Text('-', style: theme.typography.body.xs),
            ),

            // 6. Days Overdue Badge
            SizedBox(
              width: 120,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  key: Key('overdue_badge_${child.id}'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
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
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: clinicalColors.onOverdueContainer,
                    ),
                  ),
                ),
              ),
            ),

            // 7. Action: Record Visit
            SizedBox(
              width: 190,
              child: FButton(
                key: Key('record_visit_${child.id}'),
                variant: FButtonVariant.secondary,
                size: FButtonSizeVariant.sm,
                prefix: const Icon(FLucideIcons.filePlus2, size: 16),
                onPress: onRecordVisit,
                child: const Flexible(
                  child: Text(
                    'Record Visit',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
