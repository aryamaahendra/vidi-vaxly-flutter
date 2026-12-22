import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/l10n/enum_localizer.dart';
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
                    formatChildAge(child.dateOfBirth, l10n: l10n),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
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
                            '${dose.vaccineName} ${dose.doseNumber} (${formatUtcDate(dose.dueDate, l10n: l10n)})',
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
                          '${primaryGuardian.name}${primaryGuardian.relationship != null ? ' (${localizeGuardianRelationship(primaryGuardian.relationship!, l10n)})' : ''}',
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
                                  RemixIcons.phone_line,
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
                                  RemixIcons.file_copy_line,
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
                    formatOverdueDuration(child.daysOverdue, l10n: l10n),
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
                prefix: const Icon(RemixIcons.file_add_line, size: 16),
                onPress: onRecordVisit,
                child: Flexible(
                  child: Text(
                    l10n.overdueCardRecordVisit,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.xs,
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
