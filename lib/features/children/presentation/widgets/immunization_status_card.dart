import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Card displaying overall immunization status, progress toward complete series,
/// overdue and next-due vaccine callouts, and the full schedule dose matrix.
class ImmunizationStatusCard extends ConsumerWidget {
  const ImmunizationStatusCard({super.key, required this.childId});

  final String childId;

  static String _formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final statusAsync = ref.watch(
      immunizationStatusProvider(ImmunizationStatusQuery(childId: childId)),
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: statusAsync.when(
        data: (status) {
          final series = status.seriesCompletion;
          final totalSeries = series?.totalSeries ?? 0;
          final completedSeries = series?.completedSeries ?? 0;
          final progress = totalSeries > 0
              ? (completedSeries / totalSeries)
              : 0.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with Section Title and Overall Status Badge
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text(
                    'Immunization Status',
                    style: AppTheme.displayTextStyle(context, fontSize: 17),
                  ),
                  StatusBadge.fromStatus(status.childOverallStatus.toWire()),
                ],
              ),
              const SizedBox(height: 16),

              // Series Completion Progress Bar
              if (series != null && totalSeries > 0) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Series Completion',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                        Text(
                          '$completedSeries of $totalSeries series completed',
                          key: const Key('series_completion_text'),
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        key: const Key('series_progress_indicator'),
                        value: progress,
                        minHeight: 8,
                        backgroundColor: tokens.paperAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          tokens.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Overdue Doses Callout (if any)
              if (status.overdueDoses.isNotEmpty) ...[
                Container(
                  key: const Key('overdue_callout_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.coralSoft,
                    borderRadius: BorderRadius.circular(
                      tokens.isSoft ? 12 : tokens.innerRadius,
                    ),
                    border: Border.all(
                      color: tokens.isSoft
                          ? tokens.dangerBorder
                          : tokens.borderColor,
                      width: tokens.borderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: tokens.crimson,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Overdue Vaccines (${status.overdueDoses.length})',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: tokens.crimson,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final dose in status.overdueDoses)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '• ${dose.vaccineName} Dose ${dose.doseNumber} (Due ${_formatDate(dose.dueDate)})',
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.crimson,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Next Due Doses Callout (if any)
              if (status.nextDueDoses.isNotEmpty) ...[
                Container(
                  key: const Key('next_due_callout_banner'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tokens.ochreSoft,
                    borderRadius: BorderRadius.circular(
                      tokens.isSoft ? 12 : tokens.innerRadius,
                    ),
                    border: Border.all(
                      color: tokens.isSoft
                          ? tokens.warnBorder
                          : tokens.borderColor,
                      width: tokens.borderWidth,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: tokens.warnText,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Next Due Vaccines',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: tokens.warnText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final dose in status.nextDueDoses)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Text(
                            '• ${dose.vaccineName} Dose ${dose.doseNumber} (Due ${_formatDate(dose.dueDate)})',
                            style: AppTheme.monoTextStyle(
                              context,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: tokens.warnText,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Divider(height: 1, color: tokens.divider),
              const SizedBox(height: 12),

              // Vaccine Schedule Matrix / List
              Text(
                'Dose Schedule',
                style: AppTheme.displayTextStyle(context, fontSize: 15),
              ),
              const SizedBox(height: 8),

              if (status.vaccines.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No vaccine schedules registered for child.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                )
              else
                for (final vaccine in status.vaccines) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              vaccine.vaccineName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${vaccine.administeredDoses}/${vaccine.totalDoses} doses',
                              style: AppTheme.monoTextStyle(
                                context,
                                fontSize: 11,
                                color: tokens.inkMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final dose in vaccine.doses)
                              _buildDoseChip(context, dose),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: tokens.divider),
                ],
            ],
          );
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        ),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(Icons.error_outline, color: tokens.crimson),
                const SizedBox(height: 8),
                Text(
                  'Failed to load immunization status',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.crimson,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.invalidate(
                    immunizationStatusProvider(
                      ImmunizationStatusQuery(childId: childId),
                    ),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDoseChip(BuildContext context, DoseStatusResult dose) {
    final tokens = context.visualTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 10 : tokens.badgeRadius,
        ),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Dose ${dose.doseNumber}: ',
            style: AppTheme.monoTextStyle(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          StatusBadge.fromStatus(dose.status.toWire(), compact: true),
        ],
      ),
    );
  }
}
