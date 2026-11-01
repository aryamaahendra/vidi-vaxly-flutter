import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/clinical_triage.dart';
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
    final session = ref.watch(sessionProvider);

    // Check staff assigned facilities count
    final staffAssignedFacilitiesCount = switch (session) {
      SessionAuthenticated(:final user) => user.facilities.length,
      _ => 0,
    };
    final canRecordVisit = staffAssignedFacilitiesCount > 0;

    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
          width: 1.5,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar with reset option
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Clinical Triage Resolved',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.primary,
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
                _buildDemographicsSection(theme),
                const SizedBox(height: 16),

                // Contraindications & Disability Warnings
                if ((triage.contraindications != null &&
                        triage.contraindications!.trim().isNotEmpty) ||
                    (triage.disability != null &&
                        triage.disability!.trim().isNotEmpty)) ...[
                  _buildWarningsSection(theme),
                  const SizedBox(height: 16),
                ],

                // Immunization Status & Due Alerts
                _buildImmunizationSection(theme),
                const SizedBox(height: 16),

                // Growth Measurement
                if (triage.latestGrowthMeasurement != null) ...[
                  _buildGrowthSection(theme, triage.latestGrowthMeasurement!),
                  const SizedBox(height: 16),
                ],

                // Wilayah & Guardians
                _buildWilayahAndGuardiansSection(context, theme),
                const SizedBox(height: 16),

                // Recent Visits
                if (triage.recentVisits.isNotEmpty) ...[
                  _buildRecentVisitsSection(theme),
                  const SizedBox(height: 16),
                ],

                const Divider(height: 24),

                // Bottom Action Buttons: Record Visit & Open Full Record
                _buildActionButtons(context, theme, canRecordVisit),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDemographicsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    triage.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          triage.medicalRecordId,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${triage.sex.name.toUpperCase()} • ${_formatAge(triage.dateOfBirth)} (${_formatDate(triage.dateOfBirth)})',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (triage.bloodType != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Blood: ${triage.bloodType!.name.toUpperCase()}',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onErrorContainer,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildWarningsSection(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFFFEEBA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFF856404),
                size: 20,
              ),
              SizedBox(width: 6),
              Text(
                'Clinical Attention Required',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF856404),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          if (triage.contraindications != null &&
              triage.contraindications!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Contraindications: ${triage.contraindications!}',
              style: const TextStyle(
                color: Color(0xFF856404),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (triage.disability != null &&
              triage.disability!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Disability: ${triage.disability!}',
              style: const TextStyle(
                color: Color(0xFF856404),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildImmunizationSection(ThemeData theme) {
    final status = triage.immunizationStatus;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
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
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              StatusBadge.fromStatus(status.childOverallStatus.toWire()),
              Text(
                '• ${status.dosesCompleted} doses completed',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (status.seriesCompletion != null) ...[
            const SizedBox(height: 8),
            Text(
              'Series Completion: ${status.seriesCompletion!.completedSeries}/${status.seriesCompletion!.totalSeries} completed'
              '${status.seriesCompletion!.isComplete ? ' (All Completed)' : ''}',
              style: theme.textTheme.bodySmall,
            ),
          ],

          // Overdue doses alert
          if (status.overdueDoses.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: theme.colorScheme.onErrorContainer,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Overdue Doses (${status.overdueDoses.length}):',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onErrorContainer,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: status.overdueDoses.map((dose) {
                      return Chip(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        label: Text(
                          '${dose.vaccineName} #${dose.doseNumber}',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: theme.colorScheme.errorContainer,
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
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3CD),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.schedule_rounded,
                        color: Color(0xFF856404),
                        size: 16,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Doses Due Today:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF856404),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: status.dosesDueToday.map((dose) {
                      return Chip(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        label: Text(
                          '${dose.vaccineName} #${dose.doseNumber}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF856404),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        backgroundColor: const Color(0xFFFFEEBA),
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

  Widget _buildGrowthSection(ThemeData theme, TriageGrowthMeasurement growth) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.straighten_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Latest Growth (${_formatDate(growth.visitDate)})',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _buildGrowthStat(
                theme,
                'Weight',
                '${growth.weightKg.toStringAsFixed(1)} kg',
              ),
              const SizedBox(width: 16),
              _buildGrowthStat(
                theme,
                'Height',
                '${growth.heightCm.toStringAsFixed(1)} cm',
              ),
              if (growth.headCircumferenceCm != null) ...[
                const SizedBox(width: 16),
                _buildGrowthStat(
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

  Widget _buildGrowthStat(ThemeData theme, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildWilayahAndGuardiansSection(
    BuildContext context,
    ThemeData theme,
  ) {
    final wilayah = triage.wilayah;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Wilayah summary
        Row(
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 18,
              color: theme.colorScheme.primary,
            ),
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
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant,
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
                  const Icon(Icons.person_outline_rounded, size: 16),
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
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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

  Widget _buildRecentVisitsSection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Clinical Visits (${triage.recentVisits.length}):',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        ...triage.recentVisits.take(3).map((visit) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                const Icon(Icons.event_available_rounded, size: 16),
                const SizedBox(width: 6),
                Text(
                  '${_formatDate(visit.visitDate)} @ ${visit.facilityName}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (visit.administeredVaccines.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '(${visit.administeredVaccines.join(', ')})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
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
