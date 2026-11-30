import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/clinical_triage.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Comprehensive clinical triage summary card.
///
/// Renders:
/// - Demographics header (name, medicalRecordId, age, dateOfBirth, sex)
/// - Blood type badge
/// - Contraindications & disabilities warning banner/chips (amber/red highlight)
/// - Wilayah (village, subdistrict, district, province)
/// - Guardians list with relationship, phone, and copy action
/// - Immunization status badge (UpToDate, CompleteForAge, Overdue, etc.)
/// - Doses due today (amber alert if present)
/// - Overdue doses (red alert if present)
/// - Series completion summary
/// - Latest growth measurement (weight, height, head circumference, date)
/// - Recent visits list
/// - Actions:
///   - Record Visit button: disabled with helper tooltip when staff has 0 facilities;
///     navigates to `/children/${child.id}/visits/new` when enabled.
///   - Open Full Record button: navigates to `/children/${child.id}`.
class TriageSummaryCard extends ConsumerWidget {
  const TriageSummaryCard({super.key, required this.triage, this.onReset});

  final ClinicalTriage triage;
  final VoidCallback? onReset;

  String _formatAge(DateTime dob) {
    final now = DateTime.now();
    var years = now.year - dob.year;
    var months = now.month - dob.month;
    var days = now.day - dob.day;

    if (days < 0) {
      months--;
    }
    if (months < 0) {
      years--;
      months += 12;
    }

    if (years > 0) {
      return '$years yr ${months > 0 ? '$months mo' : ''}'.trim();
    }
    if (months > 0) {
      return '$months mo';
    }
    return '${now.difference(dob).inDays} days';
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final tokens = context.visualTokens;
    final session = ref.watch(sessionProvider);

    // Check staff assigned facilities count
    final staffAssignedFacilitiesCount = switch (session) {
      SessionAuthenticated(:final user) => user.facilities.length,
      _ => 0,
    };
    final canRecordVisit = staffAssignedFacilitiesCount > 0;

    return AppSurfaceCard(
      padding: EdgeInsets.zero,
      borderColor: tokens.isSoft
          ? tokens.primary.withValues(alpha: 0.35)
          : tokens.borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar with reset option
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.primarySoft,
              border: Border(
                bottom: BorderSide(
                  color: tokens.divider,
                  width: tokens.borderWidth,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: tokens.primarySoftText,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Clinical Triage Resolved',
                    style: AppTheme.displayTextStyle(
                      context,
                      fontSize: 16,
                      color: tokens.primarySoftText,
                    ),
                  ),
                ),
                if (onReset != null)
                  TextButton.icon(
                    key: const Key('triage_scan_again_action'),
                    onPressed: onReset,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('New Scan'),
                  ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Demographics Row: Name, ID, Age, DOB, Sex, Blood Type
                _buildDemographicsSection(context, theme),
                const SizedBox(height: 16),

                // Contraindications & Disability Warnings
                if ((triage.contraindications != null &&
                        triage.contraindications!.trim().isNotEmpty) ||
                    (triage.disability != null &&
                        triage.disability!.trim().isNotEmpty)) ...[
                  _buildWarningsSection(),
                  const SizedBox(height: 16),
                ],

                // Immunization Status & Due Alerts
                _buildImmunizationSection(context, theme),
                const SizedBox(height: 16),

                // Growth Measurement
                if (triage.latestGrowthMeasurement != null) ...[
                  _buildGrowthSection(
                    context,
                    theme,
                    triage.latestGrowthMeasurement!,
                  ),
                  const SizedBox(height: 16),
                ],

                // Wilayah & Guardians
                _buildWilayahAndGuardiansSection(context, theme),
                const SizedBox(height: 16),

                // Recent Visits
                if (triage.recentVisits.isNotEmpty) ...[
                  _buildRecentVisitsSection(context, theme),
                  const SizedBox(height: 16),
                ],

                Divider(height: 24, color: tokens.divider),

                // Bottom Action Buttons: Record Visit & Open Full Record
                _buildActionButtons(context, theme, canRecordVisit),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemographicsSection(BuildContext context, ThemeData theme) {
    final tokens = context.visualTokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InitialsAvatar(
          name: triage.name,
          seed: triage.medicalRecordId,
          size: 46,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                triage.name,
                style: AppTheme.displayTextStyle(context, fontSize: 20),
              ),
              const SizedBox(height: 4),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.paperAlt,
                      borderRadius: BorderRadius.circular(
                        tokens.isSoft ? 8 : 4,
                      ),
                    ),
                    child: Text(
                      triage.medicalRecordId,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                  Text(
                    '${triage.sex.name.toUpperCase()} • ${_formatAge(triage.dateOfBirth)} (${_formatDate(triage.dateOfBirth)})',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (triage.bloodType != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.coralSoft,
              borderRadius: BorderRadius.circular(tokens.badgeRadius),
              border: Border.all(
                color: tokens.isSoft ? tokens.dangerBorder : tokens.borderColor,
                width: tokens.borderWidth,
              ),
            ),
            child: Text(
              'Blood: ${triage.bloodType!.name.toUpperCase()}',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: tokens.crimson,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWarningsSection() {
    final parts = <String>[
      if (triage.contraindications != null &&
          triage.contraindications!.trim().isNotEmpty)
        'Contraindications: ${triage.contraindications!}',
      if (triage.disability != null && triage.disability!.trim().isNotEmpty)
        'Disability: ${triage.disability!}',
    ];
    return AppAlertBanner(
      tone: AppAlertTone.warning,
      title: 'Clinical Attention Required',
      message: parts.join('\n'),
    );
  }

  Widget _buildImmunizationSection(BuildContext context, ThemeData theme) {
    final tokens = context.visualTokens;
    final status = triage.immunizationStatus;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 14 : tokens.innerRadius,
        ),
        border: tokens.isSoft
            ? null
            : Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'Immunization Status:',
                style: AppTheme.displayTextStyle(context, fontSize: 14),
              ),
              StatusBadge.fromStatus(status.childOverallStatus.toWire()),
              Text(
                '• ${status.dosesCompleted} doses completed',
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
          if (status.seriesCompletion != null) ...[
            const SizedBox(height: 8),
            Text(
              'Series Completion: ${status.seriesCompletion!.completedSeries}/${status.seriesCompletion!.totalSeries} completed'
              '${status.seriesCompletion!.isComplete ? ' (All Completed)' : ''}',
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                color: tokens.ink,
              ),
            ),
          ],

          // Overdue doses alert
          if (status.overdueDoses.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.coralSoft,
                borderRadius: BorderRadius.circular(
                  tokens.isSoft ? 10 : tokens.innerRadius,
                ),
                border: Border.all(
                  color: tokens.isSoft
                      ? tokens.dangerBorder
                      : tokens.borderColor,
                  width: tokens.isSoft ? 1.0 : 1.25,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: tokens.crimson,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Overdue Doses (${status.overdueDoses.length}):',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: tokens.crimson,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: status.overdueDoses.map((dose) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(
                            tokens.badgeRadius,
                          ),
                          border: Border.all(
                            color: tokens.isSoft
                                ? tokens.dangerBorder
                                : tokens.borderColor,
                          ),
                        ),
                        child: Text(
                          '${dose.vaccineName} #${dose.doseNumber}',
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: tokens.crimson,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],

          // Doses due today alert
          if (status.dosesDueToday.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: tokens.ochreSoft,
                borderRadius: BorderRadius.circular(
                  tokens.isSoft ? 10 : tokens.innerRadius,
                ),
                border: Border.all(
                  color: tokens.isSoft ? tokens.warnBorder : tokens.borderColor,
                  width: tokens.isSoft ? 1.0 : 1.25,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        color: tokens.warnText,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Doses Due Today:',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: tokens.warnText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: status.dosesDueToday.map((dose) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.warnIconBg,
                          borderRadius: BorderRadius.circular(
                            tokens.badgeRadius,
                          ),
                          border: Border.all(
                            color: tokens.isSoft
                                ? tokens.warnBorder
                                : tokens.borderColor,
                          ),
                        ),
                        child: Text(
                          '${dose.vaccineName} #${dose.doseNumber}',
                          style: AppTheme.monoTextStyle(
                            context,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: tokens.warnText,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGrowthSection(
    BuildContext context,
    ThemeData theme,
    TriageGrowthMeasurement growth,
  ) {
    final tokens = context.visualTokens;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.paperAlt,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 14 : tokens.innerRadius,
        ),
        border: tokens.isSoft
            ? null
            : Border.all(color: tokens.borderColor, width: 1.25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten_rounded, size: 18, color: tokens.primary),
              const SizedBox(width: 6),
              Text(
                'Latest Growth (${_formatDate(growth.visitDate)})',
                style: AppTheme.displayTextStyle(context, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildGrowthStat(
                context,
                theme,
                'Weight',
                '${growth.weightKg.toStringAsFixed(1)} kg',
              ),
              const SizedBox(width: 20),
              _buildGrowthStat(
                context,
                theme,
                'Height',
                '${growth.heightCm.toStringAsFixed(1)} cm',
              ),
              if (growth.headCircumferenceCm != null) ...[
                const SizedBox(width: 20),
                _buildGrowthStat(
                  context,
                  theme,
                  'Head Circ.',
                  '${growth.headCircumferenceCm!.toStringAsFixed(1)} cm',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrowthStat(
    BuildContext context,
    ThemeData theme,
    String label,
    String value,
  ) {
    final tokens = context.visualTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(color: tokens.inkMuted),
        ),
        Text(
          value,
          style: AppTheme.monoTextStyle(
            context,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
          ),
        ),
      ],
    );
  }

  Widget _buildWilayahAndGuardiansSection(
    BuildContext context,
    ThemeData theme,
  ) {
    final tokens = context.visualTokens;
    final wilayah = triage.wilayah;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wilayah summary
        Row(
          children: [
            Icon(Icons.location_on_outlined, size: 18, color: tokens.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Wilayah: ${wilayah.name} (${wilayah.code})',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Guardians summary
        if (triage.guardians.isNotEmpty) ...[
          Text(
            'Guardians:',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 4),
          ...triage.guardians.map((guardian) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: tokens.inkMuted,
                  ),
                  Text(
                    '${guardian.name} (${guardian.relationship})',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (guardian.phone != null &&
                      guardian.phone!.trim().isNotEmpty) ...[
                    Text(
                      guardian.phone!,
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        color: tokens.inkMuted,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Copy phone number',
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: guardian.phone!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Copied ${guardian.phone} to clipboard',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildRecentVisitsSection(BuildContext context, ThemeData theme) {
    final tokens = context.visualTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Clinical Visits (${triage.recentVisits.length}):',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        ...triage.recentVisits.take(3).map((visit) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Icon(
                  Icons.event_available_rounded,
                  size: 16,
                  color: tokens.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  '${_formatDate(visit.visitDate)} @ ${visit.facilityName}',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
                if (visit.administeredVaccines.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '(${visit.administeredVaccines.join(', ')})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.inkMuted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context,
    ThemeData theme,
    bool canRecordVisit,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 420;

        final recordVisitButton = Tooltip(
          message: canRecordVisit
              ? 'Record a vaccination or growth check-in visit'
              : 'You must have at least one assigned facility to record visits.',
          child: SizedBox(
            height: 48,
            child: FilledButton.icon(
              key: const Key('triage_record_visit_button'),
              onPressed: canRecordVisit
                  ? () => context.push('/children/${triage.id}/visits/new')
                  : null,
              icon: const Icon(Icons.add_task_rounded),
              label: const Text('Record Visit'),
            ),
          ),
        );

        final openRecordButton = SizedBox(
          height: 48,
          child: OutlinedButton.icon(
            key: const Key('triage_open_record_button'),
            onPressed: () => context.push('/children/${triage.id}'),
            icon: const Icon(Icons.folder_shared_outlined),
            label: const Text('Open Full Record'),
          ),
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              recordVisitButton,
              const SizedBox(height: 8),
              openRecordButton,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: recordVisitButton),
            const SizedBox(width: 12),
            Expanded(child: openRecordButton),
          ],
        );
      },
    );
  }
}
