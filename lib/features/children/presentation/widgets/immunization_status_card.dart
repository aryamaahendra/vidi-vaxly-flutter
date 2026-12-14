import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Immunization Schedule card matching ChildDetailPage.tsx:
/// Header with completion ratio, progress bar, overdue & next-due callouts,
/// and 2-column vaccine dose matrix.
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
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final isOnline = ref.watch(connectivityProvider).isEffectivelyOnline;
    final statusAsync = ref.watch(
      immunizationStatusProvider(ImmunizationStatusQuery(childId: childId)),
    );

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: statusAsync.when(
        data: (status) {
          final series = status.seriesCompletion;
          final totalSeries = series?.totalSeries ?? 0;
          final completedSeries = series?.completedSeries ?? 0;
          final progress = totalSeries > 0
              ? (completedSeries / totalSeries).clamp(0.0, 1.0)
              : 0.0;
          final percent = (progress * 100).round();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Immunization Schedule',
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: 16,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  Text(
                    '$completedSeries/$totalSeries ($percent%)',
                    key: const Key('series_completion_text'),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: tokens.tealDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Progress bar
              Container(
                key: const Key('series_progress_indicator'),
                height: 10,
                decoration: BoxDecoration(
                  color: tokens.paperAlt,
                  borderRadius: BorderRadius.circular(tokens.badgeRadius),
                  border: Border.all(color: tokens.borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: progress,
                  child: Container(color: tokens.primary),
                ),
              ),

              if (status.overdueDoses.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  key: const Key('overdue_callout_banner'),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.coralSoft,
                    borderRadius: BorderRadius.circular(tokens.inputRadius),
                    border: Border.all(color: tokens.borderColor),
                  ),
                  child: Text.rich(
                    TextSpan(
                      style: typography.body.xs,
                      children: [
                        TextSpan(
                          text: 'Overdue: ',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: tokens.crimson,
                          ),
                        ),
                        TextSpan(
                          text: status.overdueDoses
                              .map(
                                (d) =>
                                    '${d.vaccineName} #${d.doseNumber} (${_formatDate(d.dueDate)})',
                              )
                              .join(', '),
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: tokens.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              if (status.nextDueDoses.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text.rich(
                  key: const Key('next_due_callout_banner'),
                  TextSpan(
                    style: typography.body.xs,
                    children: [
                      TextSpan(
                        text: 'Next due: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                        ),
                      ),
                      TextSpan(
                        text: status.nextDueDoses
                            .map(
                              (d) =>
                                  '${d.vaccineName} #${d.doseNumber} (${_formatDate(d.dueDate)})',
                            )
                            .join(' · '),
                        style: TextStyle(color: tokens.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),
              Container(height: 1, color: tokens.divider),

              if (status.vaccines.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No vaccine schedules registered for child.',
                    style: typography.body.xs.copyWith(color: tokens.inkMuted),
                  ),
                )
              else
                for (int i = 0; i < status.vaccines.length; i++) ...[
                  if (i > 0) Container(height: 1, color: tokens.divider),
                  _VaccineDoseGroup(vaccine: status.vaccines[i]),
                ],
            ],
          );
        },
        loading: () => const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: FCircularProgress(),
          ),
        ),
        error: (err, _) {
          final isOfflineUnavailable =
              !isOnline ||
              (err is AppException &&
                  (err.code == AppErrorCode.networkError ||
                      err.message == 'Available when online'));
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Icon(
                    isOfflineUnavailable
                        ? FLucideIcons.wifiOff
                        : FLucideIcons.alertCircle,
                    color: isOfflineUnavailable
                        ? tokens.inkMuted
                        : tokens.crimson,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isOfflineUnavailable
                        ? 'Immunization eligibility is available when online'
                        : 'Failed to load immunization status',
                    textAlign: TextAlign.center,
                    style: typography.body.sm.copyWith(
                      color: isOfflineUnavailable
                          ? tokens.inkMuted
                          : tokens.crimson,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FButton(
                    variant: .ghost,
                    onPress: () => ref.invalidate(
                      immunizationStatusProvider(
                        ImmunizationStatusQuery(childId: childId),
                      ),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VaccineDoseGroup extends StatelessWidget {
  const _VaccineDoseGroup({required this.vaccine});

  final VaccineStatusResult vaccine;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            vaccine.vaccineName,
            style: typography.body.xs.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 8),
          for (int i = 0; i < vaccine.doses.length; i += 2) ...[
            if (i > 0) const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _DosePill(dose: vaccine.doses[i])),
                const SizedBox(width: 8),
                Expanded(
                  child: i + 1 < vaccine.doses.length
                      ? _DosePill(dose: vaccine.doses[i + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DosePill extends StatelessWidget {
  const _DosePill({required this.dose});

  final DoseStatusResult dose;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    final (Color bg, Color fg, IconData icon) = switch (dose.status) {
      DoseStatus.administered || DoseStatus.administeredOffSchedule => (
        tokens.primarySoft,
        tokens.tealDeep,
        FLucideIcons.checkCircle2,
      ),
      DoseStatus.overdue => (
        tokens.coralSoft,
        tokens.crimson,
        FLucideIcons.alertCircle,
      ),
      DoseStatus.notYetDue => (
        tokens.paper,
        tokens.inkMuted,
        FLucideIcons.clock,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(tokens.innerRadius),
        border: Border.all(color: tokens.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Dose ${dose.doseNumber}',
              overflow: TextOverflow.ellipsis,
              style: typography.body.xs2.copyWith(
                fontWeight: FontWeight.w600,
                color: fg,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 14, color: fg),
        ],
      ),
    );
  }
}
