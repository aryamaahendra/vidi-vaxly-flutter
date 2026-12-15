import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Dossier card presenting a health facility assigned to the authenticated user.
class FacilityCard extends StatelessWidget {
  const FacilityCard({super.key, required this.facility});

  final AssignedFacility facility;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final wilayah = facility.wilayah;

    final typeName = facility.type.name;
    final formattedType = typeName.isEmpty
        ? typeName
        : '${typeName[0].toUpperCase()}${typeName.substring(1)}';

    final (badgeBg, badgeFg) = facility.type == FacilityType.puskesmas
        ? (tokens.skySoft, tokens.skyText)
        : (tokens.primarySoft, tokens.tealDeep);

    final locationParts = <String>[
      if (wilayah != null && wilayah.name.isNotEmpty) wilayah.name,
      if (facility.address != null && facility.address!.isNotEmpty)
        facility.address!,
    ];

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  facility.code ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: tokens.inkMuted,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                facility.active
                    ? context.l10n.facilityStatusActive
                    : context.l10n.facilityStatusInactive,
                style: typography.body.xs3.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: facility.active ? tokens.tealDeep : tokens.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  facility.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: 14,
                    color: tokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(tokens.badgeRadius),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  child: Text(
                    formattedType,
                    style: typography.body.xs3.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (locationParts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(height: 1, color: tokens.divider),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1.5),
                  child: Icon(
                    FLucideIcons.mapPin,
                    size: 14,
                    color: tokens.inkMuted,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    locationParts.join(' · '),
                    style: typography.body.xs3.copyWith(
                      fontSize: 11,
                      height: 1.35,
                      color: tokens.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
