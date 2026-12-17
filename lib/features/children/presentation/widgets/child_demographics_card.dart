import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Demographics summary card matching ChildDetailPage.tsx:
/// MRID + Name + Overall Status on top, followed by a 2-column metadata grid.
class ChildDemographicsCard extends ConsumerWidget {
  const ChildDemographicsCard({super.key, required this.child});

  final ChildDetail child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final statusAsync = ref.watch(
      immunizationStatusProvider(ImmunizationStatusQuery(childId: child.id)),
    );
    final overallStatus = statusAsync.value?.childOverallStatus;

    final sexLabel = child.sex.localizedLabel(l10n);
    final bloodLabel = child.bloodType != null
        ? ' · ${child.bloodType!.toWire()}'
        : '';

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      child.isProvisional
                          ? l10n.childCardProvisionalSync
                          : child.medicalRecordId,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        color: tokens.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      child.name,
                      key: const Key('kms_child_name'),
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: 20,
                        color: tokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
              if (overallStatus != null) ...[
                const SizedBox(width: 12),
                Text(
                  overallStatus.localizedLabel(l10n),
                  style: typography.body.xs.copyWith(
                    fontWeight: FontWeight.w700,
                    color: overallStatus == ChildOverallStatus.overdue
                        ? tokens.crimson
                        : tokens.tealDeep,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: tokens.divider),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MetaItem(
                  label: l10n.childDemoDateOfBirth,
                  value:
                      '${formatUtcDate(child.dateOfBirth, l10n: l10n)} (${formatChildAge(child.dateOfBirth, l10n: l10n)})',
                  isMono: true,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetaItem(
                  label: l10n.childDemoSexBloodType,
                  value: '$sexLabel$bloodLabel',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MetaItem(
                      label: l10n.childDemoDomicileWilayah,
                      value: child.wilayah.name,
                    ),
                    if (child.wilayah.code != null &&
                        child.wilayah.code!.isNotEmpty)
                      Text(
                        child.wilayah.code!,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 11,
                          color: tokens.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetaItem(
                  label: l10n.childDemoRecordStatus,
                  value: child.active
                      ? l10n.userStatusActive
                      : l10n.userStatusInactive,
                ),
              ),
            ],
          ),
          if (child.nik != null && child.nik!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _MetaItem(
              label: l10n.childDemoNik,
              value: child.nik!,
              isMono: true,
            ),
          ],
          if (child.placeOfBirth != null && child.placeOfBirth!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _MetaItem(
              label: l10n.childDemoPlaceOfBirth,
              value: child.placeOfBirth!,
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({
    required this.label,
    required this.value,
    this.isMono = false,
  });

  final String label;
  final String value;
  final bool isMono;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: typography.body.xs.copyWith(color: tokens.inkMuted)),
        const SizedBox(height: 2),
        Text(
          value,
          style: isMono
              ? AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: tokens.ink,
                )
              : typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
        ),
      ],
    );
  }
}
