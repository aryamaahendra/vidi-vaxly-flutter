import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_list_item.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Table-like row view for expanded (desktop/tablet landscape) layouts.
class ChildTableRow extends StatelessWidget {
  const ChildTableRow({super.key, required this.child, required this.onTap});

  final ChildListItem child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final primaryGuardian = child.guardians.firstOrNull;

    return FTappable(
      key: Key('child_row_${child.id}'),
      onPress: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.divider)),
        ),
        child: Row(
          children: [
            // Name & MRID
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
                      children: [
                        Text(
                          child.name,
                          style: typography.body.sm.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          child.isProvisional
                              ? l10n.childCardProvisionalSync
                              : child.medicalRecordId,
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
            // DOB & Age
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatUtcDate(child.dateOfBirth, l10n: l10n),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      color: tokens.ink,
                    ),
                  ),
                  Text(
                    formatChildAge(child.dateOfBirth, l10n: l10n),
                    style: typography.body.xs3.copyWith(color: tokens.inkMuted),
                  ),
                ],
              ),
            ),
            // Sex
            SizedBox(
              width: 70,
              child: Text(
                child.sex.localizedLabel(l10n),
                style: typography.body.xs2,
              ),
            ),
            // Wilayah
            Expanded(
              flex: 2,
              child: Text(
                child.wilayah.name,
                style: typography.body.xs2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Guardian
            Expanded(
              flex: 2,
              child: Text(
                primaryGuardian != null
                    ? '${primaryGuardian.name} (${primaryGuardian.relationshipType.localizedLabel(l10n)})'
                    : '-',
                style: typography.body.xs2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Growth / Last Visit
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (child.latestGrowthMeasurement != null)
                    Text(
                      '${child.latestGrowthMeasurement!.weightKg.toStringAsFixed(1)} kg / ${child.latestGrowthMeasurement!.heightCm.toStringAsFixed(1)} cm',
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 11,
                        color: tokens.ink,
                      ),
                    ),
                  if (child.lastVisitDate != null)
                    Text(
                      l10n.childrenRowVisitPrefix(
                        formatUtcDate(child.lastVisitDate!, l10n: l10n),
                      ),
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 11,
                        color: tokens.inkMuted,
                      ),
                    ),
                  if (child.latestGrowthMeasurement == null &&
                      child.lastVisitDate == null)
                    Text('-', style: typography.body.xs2),
                ],
              ),
            ),
            // Status Badge
            SizedBox(
              width: 170,
              child: child.immunizationStatus != null
                  ? StatusBadge.fromStatus(
                      child.immunizationStatus!.childOverallStatus,
                      compact: true,
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
