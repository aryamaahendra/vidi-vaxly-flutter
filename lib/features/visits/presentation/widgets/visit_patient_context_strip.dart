import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';

/// Compact patient identity strip shown at the top of the clinical visit form.
class VisitPatientContextStrip extends StatelessWidget {
  const VisitPatientContextStrip({super.key, required this.childAsync});

  final AsyncValue<ChildDetail> childAsync;

  @override
  Widget build(BuildContext context) {
    return childAsync.when(
      loading: () => const AppSurfaceCard(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Center(child: FCircularProgress(size: .sm)),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (child) => _LoadedPatientStrip(child: child),
    );
  }
}

class _LoadedPatientStrip extends StatelessWidget {
  const _LoadedPatientStrip({required this.child});

  final ChildDetail child;

  String _formatAge(DateTime dob) {
    final now = DateTime.now();
    var months = (now.year - dob.year) * 12 + (now.month - dob.month);
    if (now.day < dob.day) months -= 1;
    if (months < 0) months = 0;
    if (months < 1) {
      final days = now.difference(dob).inDays.clamp(0, 31);
      return '$days d';
    }
    if (months < 24) return '$months mo';
    final years = months ~/ 12;
    final rem = months % 12;
    return rem == 0 ? '$years yr' : '$years yr $rem mo';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final sexLabel = switch (child.sex) {
      ChildSex.male => 'Male',
      ChildSex.female => 'Female',
    };

    return AppSurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      color: tokens.paperAlt,
      child: Row(
        children: [
          InitialsAvatar(name: child.name, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  child.name,
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${_formatAge(child.dateOfBirth)} · $sexLabel · MRN ${child.medicalRecordId}',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: typography.body.xs3.fontSize,
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(tokens.badgeRadius),
              border: Border.all(
                color: tokens.divider,
                width: tokens.borderWidth,
              ),
            ),
            child: Text(
              child.wilayah.name,
              style: AppTheme.monoTextStyle(
                context,
                fontSize: typography.body.xs3.fontSize,
                fontWeight: FontWeight.w600,
                color: tokens.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
