import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_filter_chip.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Interactive quick-select wrap chips displaying recommended and overdue doses
/// evaluated as of the selected visit date.
class RecommendedDosesSection extends StatelessWidget {
  const RecommendedDosesSection({
    super.key,
    required this.statusAsync,
    required this.selectedDoses,
    required this.onDoseToggled,
  });

  final AsyncValue<ImmunizationStatus> statusAsync;
  final List<({String vaccineId, int doseNumber})> selectedDoses;
  final void Function(DoseStatusResult dose) onDoseToggled;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(RemixIcons.sparkling_line, size: 20, color: tokens.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.visitRecommendedSectionTitle,
                  style: context.theme.typography.display.xs,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.visitRecommendedSectionSubtitle,
            style: typography.body.xs.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: 12),
          statusAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: FCircularProgress(size: .sm)),
            ),
            error: (err, _) => AppAlertBanner(
              tone: AppAlertTone.danger,
              message: l10n.visitRecommendedLoadError,
            ),
            data: (status) {
              // Combine overdue and nextDue doses
              final allRecommended = <DoseStatusResult>[
                ...status.overdueDoses,
                ...status.nextDueDoses,
              ];

              // Deduplicate if identical vaccineId + doseNumber appears in both
              final seen = <String>{};
              final uniqueDoses = <DoseStatusResult>[];
              for (final d in allRecommended) {
                final key = '${d.vaccineId}_${d.doseNumber}';
                if (seen.add(key)) {
                  uniqueDoses.add(d);
                }
              }

              if (uniqueDoses.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.paperAlt,
                    borderRadius: BorderRadius.circular(tokens.innerRadius),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        RemixIcons.checkbox_circle_line,
                        size: 20,
                        color: tokens.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.visitRecommendedEmpty,
                          style: typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: uniqueDoses.map((dose) {
                  final isSelected = selectedDoses.any(
                    (s) =>
                        s.vaccineId == dose.vaccineId &&
                        s.doseNumber == dose.doseNumber,
                  );

                  return AppFilterChip(
                    key: Key(
                      'recommended_chip_${dose.vaccineId}_${dose.doseNumber}',
                    ),
                    label: '${dose.vaccineName} #${dose.doseNumber}',
                    selected: isSelected,
                    onSelected: (_) => onDoseToggled(dose),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
