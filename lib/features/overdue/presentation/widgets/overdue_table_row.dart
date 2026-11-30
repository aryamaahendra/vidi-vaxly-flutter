import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

    return InkWell(
      key: Key('overdue_row_${child.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(
        tokens.isSoft ? 12 : tokens.innerRadius,
      ),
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
                          style: theme.textTheme.bodyMedium?.copyWith(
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
                    style: theme.textTheme.labelSmall?.copyWith(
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
                    style: theme.textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (child.facilityName != null &&
                      child.facilityName!.trim().isNotEmpty)
                    Text(
                      child.facilityName!,
                      style: theme.textTheme.labelSmall?.copyWith(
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
                            borderRadius: BorderRadius.circular(
                              tokens.isSoft ? 6 : 4,
                            ),
                            border: Border.all(
                              color: tokens.isSoft
                                  ? clinicalColors.overdue.withValues(
                                      alpha: 0.25,
                                    )
                                  : tokens.borderColor,
                              width: tokens.isSoft ? 1.0 : 1.25,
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
                  : Text('-', style: theme.textTheme.bodySmall),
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
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (primaryGuardian.phone != null &&
                            primaryGuardian.phone!.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          InkWell(
                            key: Key('copy_phone_${child.id}'),
                            borderRadius: BorderRadius.circular(4),
                            onTap: () => _copyPhoneNumber(
                              context,
                              primaryGuardian.phone!,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.phone_outlined,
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
                                  Icons.copy_rounded,
                                  size: 11,
                                  color: tokens.primarySoftText,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    )
                  : Text('-', style: theme.textTheme.bodySmall),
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
              ),
            ),

            // 7. Action: Record Visit
            SizedBox(
              width: 140,
              child: FilledButton.tonalIcon(
                key: Key('record_visit_${child.id}'),
                onPressed: onRecordVisit,
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.post_add_rounded, size: 16),
                label: const Text(
                  'Record Visit',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
